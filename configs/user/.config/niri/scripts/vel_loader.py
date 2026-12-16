#!/usr/bin/env python3
import json
import os
import queue
import re
import shlex
import shutil
import signal
import subprocess
import sys
import threading
import time

DEFAULT_CONFIG_PATH = os.path.expanduser("~/.config/niri/configs/vel-loader-startup-list.json")
DEFAULT_SPLASH_QML = os.path.expanduser("~/.config/niri/scripts/VelSplash.qml")


def strip_json_comments(text):
    """Remove // and /* */ comments outside string literals."""
    out = []
    i = 0
    n = len(text)
    in_str = False
    escaped = False
    while i < n:
        ch = text[i]
        if in_str:
            out.append(ch)
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif ch == '"':
                in_str = False
            i += 1
        else:
            if ch == '"':
                in_str = True
                out.append(ch)
                i += 1
            elif ch == "/" and i + 1 < n and text[i + 1] == "/":
                i += 2
                while i < n and text[i] != "\n":
                    i += 1
            elif ch == "/" and i + 1 < n and text[i + 1] == "*":
                i += 2
                while i + 1 < n and not (text[i] == "*" and text[i + 1] == "/"):
                    i += 1
                i += 2
            else:
                out.append(ch)
                i += 1
    return "".join(out)


def load_config(path):
    if not os.path.exists(path):
        return {
            "default_timeout_ms": 30000,
            "close_unexpected_windows": True,
            "splash_qml": DEFAULT_SPLASH_QML,
            "steps": [],
        }
    with open(path, "r", encoding="utf-8") as f:
        cleaned = strip_json_comments(f.read())
    return json.loads(cleaned)


def expand_command(cmd):
    if isinstance(cmd, str):
        args = shlex.split(cmd)
    else:
        args = list(cmd)
        # 若陣列僅有一個含空白的字串且非實際存在的可執行檔路徑，容錯拆分為指令與參數（例如 ["sleep 30"]）
        if len(args) == 1 and isinstance(args[0], str) and any(c.isspace() for c in args[0]):
            candidate = os.path.expanduser(os.path.expandvars(args[0]))
            if not os.path.exists(candidate) and not shutil.which(args[0]):
                args = shlex.split(args[0])
    if not args:
        return []
    expanded = [os.path.expanduser(os.path.expandvars(args[0]))]
    for arg in args[1:]:
        if arg.startswith("~/") or arg == "~":
            expanded.append(os.path.expanduser(arg))
        else:
            expanded.append(arg)
    return expanded


def read_cmdline(pid):
    if not pid:
        return ""
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            return f.read().replace(b"\x00", b" ").decode("utf-8", errors="ignore").lower()
    except OSError:
        return ""


def read_ppid(pid):
    try:
        with open(f"/proc/{pid}/stat", "r", encoding="utf-8", errors="ignore") as f:
            data = f.read()
        rparen = data.rfind(")")
        if rparen == -1:
            return 0
        fields = data[rparen + 2 :].split()
        if len(fields) >= 2:
            return int(fields[1])
    except (OSError, ValueError):
        pass
    return 0


def has_task_env(pid, task_id):
    if not pid or not task_id:
        return False
    needle = f"VEL_LOADER_TASK_ID={task_id}".encode("utf-8")
    try:
        with open(f"/proc/{pid}/environ", "rb") as f:
            return needle in f.read().split(b"\x00")
    except OSError:
        return False


SHELL_WRAPPERS = {"sh", "bash", "zsh", "fish", "dash", "env"}
PRIVILEGE_WRAPPERS = {"sudo", "pkexec", "doas"}


def _resolve_target_execs(cmd0):
    names = set()
    paths = set()
    base = os.path.basename(cmd0).lower()
    if base:
        names.add(base)

    resolved = shutil.which(cmd0) if not os.path.isabs(cmd0) and os.sep not in cmd0 else cmd0
    if resolved and os.path.exists(resolved):
        real = os.path.realpath(resolved)
        paths.add(real)
        names.add(os.path.basename(resolved).lower())
        names.add(os.path.basename(real).lower())
        try:
            if os.path.getsize(real) <= 4096:
                with open(real, "rb") as f:
                    raw = f.read()
                if raw.startswith(b"#!"):
                    text = raw.decode("utf-8", errors="ignore")
                    for target in re.findall(r"\bexec\s+([^\s\"']+)", text):
                        t_base = os.path.basename(target).lower()
                        if t_base and t_base not in SHELL_WRAPPERS:
                            names.add(t_base)
                        if os.path.isabs(target) and os.path.exists(target):
                            paths.add(os.path.realpath(target))
        except OSError:
            pass

    if "google-chrome" in names or "google-chrome-stable" in names:
        names.add("chrome")
    return names, paths


def _get_protected_pids():
    protected = {os.getpid()}
    cur = os.getpid()
    while cur > 1:
        ppid = read_ppid(cur)
        if ppid <= 1 or ppid in protected:
            break
        protected.add(ppid)
        cur = ppid
    return protected


def _find_matching_pids(cmd0):
    names, paths = _resolve_target_execs(cmd0)
    if not names and not paths:
        return []
    comm_names = {n[:15] for n in names}
    uid = os.getuid()
    protected = _get_protected_pids()
    matched = []

    try:
        entries = os.listdir("/proc")
    except OSError:
        return []

    for entry in entries:
        if not entry.isdigit():
            continue
        pid = int(entry)
        if pid in protected:
            continue
        proc_dir = f"/proc/{pid}"
        try:
            if os.stat(proc_dir).st_uid != uid:
                continue
        except OSError:
            continue

        is_match = False
        try:
            exe = os.path.realpath(os.readlink(f"{proc_dir}/exe"))
            if exe in paths or os.path.basename(exe).lower() in names:
                is_match = True
        except OSError:
            pass

        if not is_match:
            try:
                with open(f"{proc_dir}/comm", "r", encoding="utf-8", errors="ignore") as f:
                    if f.read().strip().lower() in comm_names:
                        is_match = True
            except OSError:
                pass

        if not is_match:
            try:
                with open(f"{proc_dir}/cmdline", "rb") as f:
                    argv0 = f.read().split(b"\x00", 1)[0].decode("utf-8", errors="ignore")
                if argv0 and os.path.basename(argv0).lower() in names:
                    is_match = True
            except OSError:
                pass

        if is_match:
            matched.append(pid)

    return matched


def _pid_alive(pid):
    return os.path.exists(f"/proc/{pid}")


def kill_existing_processes(cmd0):
    pids = _find_matching_pids(cmd0)
    if not pids:
        return

    for pid in pids:
        try:
            os.kill(pid, signal.SIGTERM)
        except OSError:
            pass

    deadline = time.monotonic() + 1.5
    alive = [p for p in pids if _pid_alive(p)]
    while alive and time.monotonic() < deadline:
        time.sleep(0.05)
        alive = [p for p in alive if _pid_alive(p)]

    if alive:
        for pid in alive:
            try:
                os.kill(pid, signal.SIGKILL)
            except OSError:
                pass
        deadline = time.monotonic() + 0.5
        while alive and time.monotonic() < deadline:
            time.sleep(0.05)
            alive = [p for p in alive if _pid_alive(p)]


def get_layers_output():
    try:
        res = subprocess.run(
            ["niri", "msg", "layers"],
            capture_output=True,
            text=True,
            timeout=2,
        )
        return res.stdout
    except Exception:
        return ""


def close_splash_via_ipc(splash_qml):
    if not splash_qml:
        return
    splash_path = os.path.expanduser(os.path.expandvars(splash_qml))
    try:
        subprocess.run(
            ["qs", "ipc", "-p", splash_path, "call", "splash", "close"],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=3,
        )
    except Exception:
        pass


class NiriEventWatcher:
    def __init__(self, close_unexpected=True):
        self.close_unexpected = close_unexpected
        self.seen_wids = set()
        self.events = queue.Queue()
        self._stop = False
        self.proc = subprocess.Popen(
            ["niri", "msg", "--json", "event-stream"],
            stdout=subprocess.PIPE,
            text=True,
            bufsize=1,
        )
        self._thread = threading.Thread(target=self._reader, daemon=True)
        self._thread.start()

    def _reader(self):
        try:
            for line in self.proc.stdout:
                if self._stop:
                    break
                line = line.strip()
                if not line:
                    continue
                try:
                    ev = json.loads(line)
                except Exception:
                    continue
                windows = []
                if "WindowsChanged" in ev:
                    windows = ev["WindowsChanged"].get("windows", [])
                elif "WindowOpenedOrChanged" in ev:
                    w = ev["WindowOpenedOrChanged"].get("window")
                    if w:
                        windows = [w]
                if windows:
                    self.events.put(windows)
        except Exception:
            pass

    def close(self):
        self._stop = True
        if self.proc and self.proc.poll() is None:
            self.proc.terminate()


class TaskState:
    def __init__(self, spec, default_timeout_ms):
        self.spec = spec
        self.name = spec.get("name") or (
            spec["command"][0] if isinstance(spec.get("command"), list) and spec.get("command") else str(spec.get("command", "task"))
        )
        self.command = expand_command(spec["command"]) if spec.get("command") else []
        self.layers = list(spec.get("layers", []))
        if spec.get("layer"):
            self.layers.append(spec["layer"])

        has_silent_key = any(k in spec for k in ("silent", "slient", "close_window"))
        self.silent = bool(spec.get("silent", spec.get("slient", spec.get("close_window", False))))

        if "wait" in spec:
            self.wait = spec["wait"]
        elif self.layers:
            self.wait = "layer"
        elif self.silent:
            self.wait = "window"
        else:
            self.wait = "exit"

        if not has_silent_key and self.wait == "window":
            self.silent = True

        self.timeout_s = spec.get("timeout_ms", default_timeout_ms) / 1000.0
        self.task_id = f"{os.getpid()}-{id(self)}-{time.monotonic_ns()}"
        cmd0_base = os.path.basename(self.command[0]).lower() if self.command else ""
        default_kill = bool(self.command) and self.wait in ("window", "none") and cmd0_base not in (SHELL_WRAPPERS | PRIVILEGE_WRAPPERS)
        self.kill_existing = bool(spec.get("kill_existing", default_kill))

        match_val = spec.get("match")
        if isinstance(match_val, list):
            self.match_tokens = [m.lower() for m in match_val if m]
        elif isinstance(match_val, str) and match_val:
            self.match_tokens = [match_val.lower()]
        else:
            self.match_tokens = []

        self.proc = None
        self.start_time = time.monotonic()
        self.done = False

    def start(self):
        self.start_time = time.monotonic()
        if self.command:
            if self.kill_existing:
                kill_existing_processes(self.command[0])
            env = os.environ.copy()
            env["VEL_LOADER_TASK_ID"] = self.task_id
            try:
                self.proc = subprocess.Popen(
                    self.command,
                    env=env,
                    stdin=subprocess.DEVNULL,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    start_new_session=True,
                )
            except OSError as e:
                print(f"WARN:{self.name}:spawn_failed:{e}", flush=True)
                self.done = True
                return
        if self.wait == "none":
            self.done = True

    def matches_window(self, w):
        pid = w.get("pid")
        if pid:
            if self.proc and pid == self.proc.pid:
                return True
            if has_task_env(pid, self.task_id):
                return True
            if self.proc:
                cur = pid
                seen = set()
                while cur > 1 and cur not in seen:
                    seen.add(cur)
                    ppid = read_ppid(cur)
                    if ppid == self.proc.pid:
                        return True
                    cur = ppid

        if self.match_tokens:
            app_id = (w.get("app_id") or "").lower()
            title = (w.get("title") or "").lower()
            cmdline = read_cmdline(pid)
            haystack = f"{app_id} {title} {cmdline}"
            return any(tok in haystack for tok in self.match_tokens)

        return False


def normalize_step(step):
    if isinstance(step, list):
        return "group", [t for t in step if t.get("enabled", True)]
    if isinstance(step, dict):
        if not step.get("enabled", True):
            return None, []
        if "group" in step:
            name = step.get("name", "group")
            return name, [t for t in step["group"] if t.get("enabled", True)]
        return step.get("name", "step"), [step]
    return None, []


def emit_status(stage_name, states):
    pending = [st.name for st in states if not st.done]
    if pending:
        print(f"STATUS:{stage_name} · {', '.join(pending)}", flush=True)
    else:
        print(f"STATUS:{stage_name} · 完成", flush=True)


def run_group(stage_name, tasks, watcher, default_timeout_ms):
    states = [TaskState(t, default_timeout_ms) for t in tasks]
    if not states:
        return

    print(f"STATUS:{stage_name} · {', '.join(st.name for st in states)}", flush=True)
    for st in states:
        st.start()
    emit_status(stage_name, states)

    last_layer_check = 0.0
    last_pending = tuple(st.name for st in states if not st.done)
    last_slow = ()
    while any(not st.done for st in states):
        now = time.monotonic()

        # 1. Drain window events
        while True:
            try:
                windows = watcher.events.get_nowait()
            except queue.Empty:
                break

            for w in windows:
                wid = w.get("id")
                if wid is None:
                    continue
                is_new = wid not in watcher.seen_wids
                if is_new:
                    watcher.seen_wids.add(wid)

                matched_any = False
                should_close = False
                for st in states:
                    if not st.done and st.wait == "window" and st.matches_window(w):
                        matched_any = True
                        if st.silent:
                            should_close = True
                        st.done = True

                if is_new and (should_close or (not matched_any and watcher.close_unexpected)):
                    subprocess.Popen(
                        ["niri", "msg", "action", "close-window", "--id", str(wid)],
                        stdin=subprocess.DEVNULL,
                        stdout=subprocess.DEVNULL,
                        stderr=subprocess.DEVNULL,
                    )

        # 2. Check process exits & timeouts
        need_layer_check = False
        for st in states:
            if st.done:
                continue
            if st.wait == "exit":
                if st.proc is None or st.proc.poll() is not None:
                    st.done = True
                    continue
            elif st.wait == "layer":
                need_layer_check = True

            if now - st.start_time >= st.timeout_s:
                print(f"TIMEOUT:{st.name}", flush=True)
                st.done = True

        # 3. Poll niri msg layers at most every 250ms if any layer task is waiting
        if need_layer_check and (now - last_layer_check >= 0.25):
            last_layer_check = now
            layers_out = get_layers_output()
            for st in states:
                if not st.done and st.wait == "layer":
                    if all(f'"{layer}"' in layers_out or layer in layers_out for layer in st.layers):
                        st.done = True

        current_pending = tuple(st.name for st in states if not st.done)
        if current_pending != last_pending:
            last_pending = current_pending
            emit_status(stage_name, states)

        current_slow = tuple(st.name for st in states if not st.done and (now - st.start_time >= 30.0))
        if current_slow != last_slow:
            last_slow = current_slow
            print(f"SLOW:{', '.join(current_slow)}", flush=True)

        if any(not st.done for st in states):
            time.sleep(0.05)

    if last_slow:
        print("SLOW:", flush=True)


def open_config_gui():
    env = os.environ.copy()
    env["VEL_LOADER_CONFIG"] = "1"
    loader_qml = os.path.join(os.path.dirname(os.path.abspath(__file__)), "VelLoader.qml")
    os.execvpe("quickshell", ["quickshell", "-p", loader_qml], env)


def main():
    args = sys.argv[1:]
    if any(a in ("-c", "--config") for a in args):
        open_config_gui()
        return

    config_path = args[0] if args else DEFAULT_CONFIG_PATH
    cfg = load_config(config_path)
    default_timeout_ms = cfg.get("default_timeout_ms", 30000)
    close_unexpected = cfg.get("close_unexpected_windows", True)
    splash_qml = cfg.get("splash_qml", DEFAULT_SPLASH_QML)

    watcher = NiriEventWatcher(close_unexpected=close_unexpected)

    def handle_sig(*_):
        watcher.close()
        sys.exit(0)

    signal.signal(signal.SIGTERM, handle_sig)
    signal.signal(signal.SIGINT, handle_sig)

    try:
        steps = []
        for raw_step in cfg.get("steps", []):
            stage_name, group_tasks = normalize_step(raw_step)
            if group_tasks:
                steps.append((stage_name, group_tasks))

        total_steps = len(steps)
        for idx, (stage_name, group_tasks) in enumerate(steps):
            print(f"PROGRESS:{idx}/{total_steps}", flush=True)
            print(f"STAGE:{stage_name}", flush=True)
            run_group(stage_name, group_tasks, watcher, default_timeout_ms)

        if total_steps > 0:
            print(f"PROGRESS:{total_steps}/{total_steps}", flush=True)
        else:
            print("PROGRESS:1/1", flush=True)

        # 額外 300ms GPU 緩衝，確保圖層與最後關閉的視窗動畫完成後通知 VelLoader 關閉 Splash
        print("STATUS:啟動完成", flush=True)
        time.sleep(0.3)
        print("DONE", flush=True)
    finally:
        watcher.close()


if __name__ == "__main__":
    main()

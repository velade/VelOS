#!/usr/bin/env python3
"""根據網路連通性自動控制 root 使用者下的 ShellCrash 狀態。

邏輯：
- 網路未連接：不做任何變更
- 網路已連接但無法直連 Google：啟動 ShellCrash（若已在運行但非 rule 模式，則切回 rule 模式）
- 網路已連接且可以直連 Google：停止 ShellCrash（透過 start.sh stop 清理 TUN 與防火牆規則，恢復純直連）
"""

import argparse
import concurrent.futures
import fcntl
import json
import os
import pwd
import re
import shutil
import signal
import socket
import ssl
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request


SERVICE_UNIT_FILE = "/etc/systemd/system/shellcrash.service"
ROOT_INSTALLED_SCRIPT = "/usr/local/libexec/vel-loader/mihomo_auto_mode.py"
SYSTEM_PROXY_ENV_FILE = "/run/velos-proxy.env"
DEFAULT_CRASH_DIRS = (
    "/usr/share/ShellCrash",
    "/etc/ShellCrash",
    "/root/ShellCrash",
)
DOMESTIC_PROBE_TARGETS = (
    ("223.5.5.5", 53),
    ("223.6.6.6", 53),
    ("119.29.29.29", 53),
)
GOOGLE_PROBE_TARGETS = (
    ("142.250.190.78", 443, "www.google.com"),
    ("172.217.160.110", 443, "www.google.com"),
    ("142.250.80.46", 443, "www.google.com"),
)


def _extract_dir_from_unit(unit_path=SERVICE_UNIT_FILE):
    if not os.path.isfile(unit_path):
        return None
    try:
        with open(unit_path, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                stripped = line.strip()
                if stripped.startswith(("ExecStartPre=", "ExecStart=")):
                    m = re.search(r"(/[^ \t]+/ShellCrash)", stripped)
                    if m and os.path.isfile(os.path.join(m.group(1), "start.sh")):
                        return m.group(1)
    except OSError:
        pass
    return None


def find_shellcrash_dir(override_dir=None):
    """尋找包含 start.sh 的 ShellCrash 安裝目錄。"""
    candidates = []
    if override_dir:
        candidates.append(override_dir)
    env_dir = os.environ.get("CRASHDIR")
    if env_dir:
        candidates.append(env_dir)
    unit_dir = _extract_dir_from_unit()
    if unit_dir:
        candidates.append(unit_dir)
    candidates.extend(DEFAULT_CRASH_DIRS)

    for path in candidates:
        if path and os.path.isfile(os.path.join(path, "start.sh")):
            return path
    return None


def _parse_int(val, default):
    try:
        return int(str(val).strip())
    except (TypeError, ValueError):
        return default


def load_shellcrash_config(crash_dir):
    """解析 <crash_dir>/configs/ShellCrash.cfg（不依賴 PyYAML）。"""
    cfg_path = os.path.join(crash_dir, "configs", "ShellCrash.cfg")
    raw = {}
    if os.path.isfile(cfg_path):
        try:
            with open(cfg_path, "r", encoding="utf-8", errors="ignore") as f:
                for line in f:
                    stripped = line.strip()
                    if not stripped or stripped.startswith("#") or "=" not in stripped:
                        continue
                    key, val = stripped.split("=", 1)
                    key = key.strip()
                    val = val.strip()
                    if len(val) >= 2 and val[0] == val[-1] and val[0] in ("'", '"'):
                        val = val[1:-1]
                    raw[key] = val
        except OSError:
            pass

    db_port = _parse_int(raw.get("db_port"), 9999)
    redir_port = _parse_int(raw.get("redir_port"), 7892)
    fwmark = _parse_int(raw.get("fwmark"), redir_port)
    return {
        "db_port": db_port,
        "secret": raw.get("secret", ""),
        "redir_port": redir_port,
        "fwmark": fwmark,
        "routing_mark": fwmark + 2,
        "redir_mod": raw.get("redir_mod", "Tun"),
    }


def is_shellcrash_running():
    """判斷 ShellCrash 服務或 CrashCore 核心是否正在運行。"""
    try:
        res = subprocess.run(
            ["systemctl", "is-active", "--quiet", "shellcrash.service"],
            timeout=2,
        )
        if res.returncode == 0:
            return True
    except Exception:
        pass

    try:
        entries = os.listdir("/proc")
    except OSError:
        return False

    for entry in entries:
        if not entry.isdigit():
            continue
        try:
            with open(f"/proc/{entry}/comm", "r", encoding="utf-8", errors="ignore") as f:
                if f.read().strip() == "CrashCore":
                    return True
        except OSError:
            pass
        try:
            with open(f"/proc/{entry}/cmdline", "rb") as f:
                argv0 = f.read().split(b"\x00", 1)[0].decode("utf-8", errors="ignore")
            if argv0 and os.path.basename(argv0) == "CrashCore":
                return True
        except OSError:
            pass
    return False


def mihomo_http_request(db_port, secret, method, path, payload=None, timeout=3.0):
    """透過 ShellCrash 暴露的 Mihomo HTTP 控制接口呼叫 API。"""
    url = f"http://127.0.0.1:{db_port}{path}"
    headers = {}
    body = None
    if secret:
        headers["Authorization"] = f"Bearer {secret}"
    if payload is not None:
        body = json.dumps(payload).encode("utf-8")
        headers["Content-Type"] = "application/json"

    req = urllib.request.Request(url, data=body, headers=headers, method=method)
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    with opener.open(req, timeout=timeout) as resp:
        raw = resp.read()
        return json.loads(raw.decode("utf-8")) if raw else None


def run_shellcrash_action(crash_dir, action):
    """以 root 身分執行 ShellCrash start.sh start|stop。"""
    if os.geteuid() != 0:
        raise PermissionError(
            "需要 root 權限才能啟停 ShellCrash（請用 sudo 執行或在 VelLoader 設定視窗註冊為系統級腳本）"
        )

    start_sh = os.path.join(crash_dir, "start.sh")
    env = os.environ.copy()
    # ShellCrash 的 start.sh 會檢查 $USER == "root" 以決定是否走 systemctl 管理服務
    env["USER"] = "root"
    env["HOME"] = "/root"
    env["CRASHDIR"] = crash_dir
    env["PATH"] = "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

    res = subprocess.run(
        ["/bin/bash", start_sh, action],
        env=env,
        capture_output=True,
        text=True,
        timeout=30,
    )
    if res.returncode != 0:
        detail = (res.stderr or res.stdout or "").strip()
        raise RuntimeError(f"ShellCrash start.sh {action} 失敗 (code {res.returncode}): {detail}")


def has_default_route():
    try:
        res = subprocess.run(
            ["ip", "route", "show", "default"],
            capture_output=True,
            text=True,
            timeout=2,
        )
        return bool(res.stdout.strip())
    except Exception:
        return False


def _get_physical_bind_ip():
    """取得非 TUN / 虛擬網卡的實體介面 IPv4 位址，用於輔助繞過 TUN 探測。"""
    virtual_prefixes = (
        "tun",
        "utun",
        "tap",
        "wg",
        "tailscale",
        "zt",
        "mihomo",
        "meta",
        "docker",
        "br-",
        "veth",
        "virbr",
    )
    try:
        res = subprocess.run(
            ["ip", "-4", "-o", "addr", "show", "scope", "global"],
            capture_output=True,
            text=True,
            timeout=2,
        )
        for line in res.stdout.splitlines():
            parts = line.split()
            if len(parts) < 4:
                continue
            ifname = parts[1].lower()
            if any(ifname.startswith(p) or p in ifname for p in virtual_prefixes):
                continue
            ip_addr = parts[3].split("/", 1)[0]
            if ip_addr:
                return ip_addr
    except Exception:
        pass
    return None


def _probe_tcp(host, port, timeout, bind_ip=None, fwmark=None):
    try:
        af = socket.AF_INET6 if ":" in host else socket.AF_INET
        sock = socket.socket(af, socket.SOCK_STREAM)
        sock.settimeout(timeout)
        with sock:
            if fwmark is not None and os.geteuid() == 0:
                try:
                    so_mark = getattr(socket, "SO_MARK", 36)
                    sock.setsockopt(socket.SOL_SOCKET, so_mark, int(fwmark))
                except OSError:
                    pass
            if bind_ip and af == socket.AF_INET:
                try:
                    sock.bind((bind_ip, 0))
                except OSError:
                    pass
            sock.connect((host, port))
            return True
    except OSError:
        return False


def check_any_tcp(targets, timeout=1.5, bind_ip=None, fwmark=None):
    """並行探測多個 IP:Port，只要任一最快連通即立刻回傳 True。"""
    if not targets:
        return False
    pool = concurrent.futures.ThreadPoolExecutor(max_workers=len(targets))
    futures = [
        pool.submit(_probe_tcp, host, port, timeout, bind_ip, fwmark)
        for host, port in targets
    ]
    try:
        for fut in concurrent.futures.as_completed(futures, timeout=timeout + 0.2):
            try:
                if fut.result():
                    return True
            except Exception:
                pass
    except (concurrent.futures.TimeoutError, TimeoutError):
        pass
    finally:
        pool.shutdown(wait=False, cancel_futures=True)
    return False


def _probe_tls(host, port, sni_host, timeout=1.8, bind_ip=None, fwmark=None):
    """直接對指定 IP:port 建立 TCP 連線並完成 TLS + SNI 握手（不走 DNS，避免 utun 本地假 SYN-ACK）。"""
    ctx = ssl.create_default_context()
    try:
        af = socket.AF_INET6 if ":" in host else socket.AF_INET
        sock = socket.socket(af, socket.SOCK_STREAM)
        sock.settimeout(timeout)
        with sock:
            if fwmark is not None and os.geteuid() == 0:
                try:
                    so_mark = getattr(socket, "SO_MARK", 36)
                    sock.setsockopt(socket.SOL_SOCKET, so_mark, int(fwmark))
                except OSError:
                    pass
            if bind_ip and af == socket.AF_INET:
                try:
                    sock.bind((bind_ip, 0))
                except OSError:
                    pass
            sock.connect((host, port))
            with ctx.wrap_socket(sock, server_hostname=sni_host):
                return True
    except (OSError, ssl.SSLError):
        return False


def check_any_tls(targets, timeout=1.8, bind_ip=None, fwmark=None):
    """並行探測多個 (IP, Port, SNI)，只要任一最快完成 TLS 握手即立刻回傳 True。"""
    if not targets:
        return False
    pool = concurrent.futures.ThreadPoolExecutor(max_workers=len(targets))
    futures = [
        pool.submit(_probe_tls, host, port, sni_host, timeout, bind_ip, fwmark)
        for host, port, sni_host in targets
    ]
    try:
        for fut in concurrent.futures.as_completed(futures, timeout=timeout + 0.3):
            try:
                if fut.result():
                    return True
            except Exception:
                pass
    except (concurrent.futures.TimeoutError, TimeoutError):
        pass
    finally:
        pool.shutdown(wait=False, cancel_futures=True)
    return False


def is_network_connected(routing_mark=None):
    if not has_default_route():
        return False
    return check_any_tcp(DOMESTIC_PROBE_TARGETS, timeout=1.2, fwmark=routing_mark)


def can_reach_google_direct(sc_running, cfg):
    """繞過 ShellCrash 代理與防火牆規則測試底層實體網路是否能直連 Google。"""
    bind_ip = _get_physical_bind_ip()
    if os.geteuid() == 0:
        # root 可直接設置 SO_MARK = routing_mark，精準繞過 table inet shellcrash / iptables
        return check_any_tls(
            GOOGLE_PROBE_TARGETS,
            timeout=1.8,
            bind_ip=bind_ip,
            fwmark=cfg["routing_mark"],
        )

    prev_mode = None
    switched_temp = False
    try:
        if sc_running:
            try:
                cur_cfg = mihomo_http_request(cfg["db_port"], cfg["secret"], "GET", "/configs")
                prev_mode = cur_cfg.get("mode") if isinstance(cur_cfg, dict) else None
                if prev_mode and prev_mode.lower() != "direct":
                    mihomo_http_request(
                        cfg["db_port"],
                        cfg["secret"],
                        "PATCH",
                        "/configs",
                        {"mode": "direct"},
                    )
                    switched_temp = True
                    time.sleep(0.1)
            except Exception:
                pass
        return check_any_tls(GOOGLE_PROBE_TARGETS, timeout=1.8, bind_ip=bind_ip)
    finally:
        if switched_temp and prev_mode:
            try:
                mihomo_http_request(
                    cfg["db_port"],
                    cfg["secret"],
                    "PATCH",
                    "/configs",
                    {"mode": prev_mode},
                )
            except Exception:
                pass


def _wait_api_and_ensure_rule(cfg, timeout_s=5.0):
    deadline = time.monotonic() + timeout_s
    while time.monotonic() < deadline:
        try:
            cur_cfg = mihomo_http_request(cfg["db_port"], cfg["secret"], "GET", "/configs", timeout=1.5)
            cur_mode = cur_cfg.get("mode") if isinstance(cur_cfg, dict) else None
            if cur_mode and cur_mode.lower() != "rule":
                mihomo_http_request(
                    cfg["db_port"],
                    cfg["secret"],
                    "PATCH",
                    "/configs",
                    {"mode": "rule"},
                    timeout=2.0,
                )
            return True
        except Exception:
            time.sleep(0.3)
    return False


def get_user_proxy_env_file(uid=None):
    if uid is None:
        xdg = os.environ.get("XDG_RUNTIME_DIR")
        if xdg:
            return os.path.join(xdg, "velos-proxy.env")
        uid = os.getuid()
    return f"/run/user/{uid}/velos-proxy.env"


def _write_env_file_atomic(path, state):
    parent = os.path.dirname(path)
    if not parent or not os.path.isdir(parent):
        return False
    tmp_path = f"{path}.tmp.{os.getpid()}"
    try:
        with open(tmp_path, "w", encoding="utf-8") as f:
            f.write(f'export VELOS_PROXY="{state}"\n')
        os.chmod(tmp_path, 0o644)
        os.replace(tmp_path, path)
        return True
    except OSError:
        try:
            if os.path.exists(tmp_path):
                os.unlink(tmp_path)
        except OSError:
            pass
        return False


def get_effective_proxy_state(cfg):
    """回傳 (state, running, mode)，其中 state 為 'On' 或 'Off'。"""
    running = is_shellcrash_running()
    if not running:
        return "Off", False, None
    mode = None
    try:
        cur_cfg = mihomo_http_request(cfg["db_port"], cfg["secret"], "GET", "/configs", timeout=1.2)
        if isinstance(cur_cfg, dict):
            mode = cur_cfg.get("mode")
    except Exception:
        mode = None
    if mode and mode.lower() == "direct":
        return "Off", True, mode
    return "On", True, mode


def sync_velos_proxy_env(state, update_session_env=True):
    """同步代理狀態至 VELOS_PROXY 環境變數與狀態檔。"""
    norm = "On" if str(state).lower() == "on" else "Off"
    os.environ["VELOS_PROXY"] = norm
    if os.geteuid() == 0:
        _write_env_file_atomic(SYSTEM_PROXY_ENV_FILE, norm)
        return norm

    _write_env_file_atomic(get_user_proxy_env_file(), norm)
    if update_session_env:
        if shutil.which("systemctl"):
            try:
                subprocess.run(
                    ["systemctl", "--user", "set-environment", f"VELOS_PROXY={norm}"],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    timeout=2,
                )
            except Exception:
                pass
        if shutil.which("dbus-update-activation-environment"):
            try:
                subprocess.run(
                    ["dbus-update-activation-environment", "--systemd", f"VELOS_PROXY={norm}"],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    timeout=2,
                )
            except Exception:
                pass
    return norm


def _find_desktop_user():
    """找出目前登入的桌面使用者 (uid, gid, username, home)。"""
    if os.geteuid() != 0:
        pw = pwd.getpwuid(os.getuid())
        return pw.pw_uid, pw.pw_gid, pw.pw_name, pw.pw_dir

    sudo_user = os.environ.get("SUDO_USER")
    if sudo_user and sudo_user != "root":
        try:
            pw = pwd.getpwnam(sudo_user)
            if os.path.exists(f"/run/user/{pw.pw_uid}/bus"):
                return pw.pw_uid, pw.pw_gid, pw.pw_name, pw.pw_dir
        except KeyError:
            pass

    if os.path.isdir("/run/user"):
        for entry in sorted(os.listdir("/run/user")):
            if not entry.isdigit():
                continue
            uid = int(entry)
            if uid < 1000:
                continue
            if os.path.exists(f"/run/user/{uid}/bus"):
                try:
                    pw = pwd.getpwuid(uid)
                    return pw.pw_uid, pw.pw_gid, pw.pw_name, pw.pw_dir
                except KeyError:
                    continue
    return None


def _is_tray_locked(uid):
    lock_path = f"/run/user/{uid}/velos-proxy-tray.lock"
    if not os.path.exists(lock_path):
        return False
    fd = None
    try:
        fd = os.open(lock_path, os.O_RDONLY)
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        fcntl.flock(fd, fcntl.LOCK_UN)
        return False
    except BlockingIOError:
        return True
    except OSError:
        return False
    finally:
        if fd is not None:
            try:
                os.close(fd)
            except OSError:
                pass


def _find_wayland_display(runtime_dir):
    if os.geteuid() != 0 and os.environ.get("WAYLAND_DISPLAY"):
        return os.environ["WAYLAND_DISPLAY"]
    try:
        for entry in sorted(os.listdir(runtime_dir)):
            if re.match(r"^wayland-\d+$", entry):
                return entry
    except OSError:
        pass
    return ""


def ensure_tray_running(crash_dir_override=None):
    """確保系統托盤常駐程式於桌面使用者會話中單實例運行。"""
    target = _find_desktop_user()
    if not target:
        return False
    uid, gid, username, home = target
    runtime_dir = f"/run/user/{uid}"
    if not os.path.exists(os.path.join(runtime_dir, "bus")):
        return False
    if _is_tray_locked(uid):
        return True

    user_script = os.path.join(home, ".config", "niri", "scripts", "mihomo_auto_mode.py")
    script_path = user_script if os.path.isfile(user_script) else os.path.abspath(__file__)
    cmd = ["/usr/bin/python3", script_path, "--tray"]
    if crash_dir_override:
        cmd.extend(["--crash-dir", crash_dir_override])

    env = {
        "HOME": home,
        "USER": username,
        "LOGNAME": username,
        "XDG_RUNTIME_DIR": runtime_dir,
        "DBUS_SESSION_BUS_ADDRESS": f"unix:path={runtime_dir}/bus",
        "PATH": "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin",
    }
    wl = _find_wayland_display(runtime_dir)
    if wl:
        env["WAYLAND_DISPLAY"] = wl
    if os.environ.get("DISPLAY"):
        env["DISPLAY"] = os.environ["DISPLAY"]
    elif os.path.exists("/tmp/.X11-unix/X0"):
        env["DISPLAY"] = ":0"

    kwargs = {
        "env": env,
        "stdin": subprocess.DEVNULL,
        "stdout": subprocess.DEVNULL,
        "stderr": subprocess.DEVNULL,
        "start_new_session": True,
    }
    if os.geteuid() == 0:
        def _drop_privs():
            os.initgroups(username, gid)
            os.setgid(gid)
            os.setuid(uid)

        kwargs["preexec_fn"] = _drop_privs

    try:
        subprocess.Popen(cmd, **kwargs)
        return True
    except OSError:
        return False


def run_privileged_self(args):
    """以 root 權限呼叫本腳本子命令（優先 sudo -n 系統級副本，失敗則回退 pkexec）。"""
    if os.geteuid() == 0:
        return subprocess.run(
            ["/usr/bin/python3", os.path.abspath(__file__), *args],
            capture_output=True,
            text=True,
            timeout=40,
        )

    if os.path.isfile(ROOT_INSTALLED_SCRIPT) and os.access(ROOT_INSTALLED_SCRIPT, os.X_OK):
        res = subprocess.run(
            ["sudo", "-n", ROOT_INSTALLED_SCRIPT, *args],
            capture_output=True,
            text=True,
            timeout=40,
        )
        if res.returncode == 0:
            return res

    if shutil.which("pkexec"):
        return subprocess.run(
            ["pkexec", "/usr/bin/python3", os.path.abspath(__file__), *args],
            capture_output=True,
            text=True,
            timeout=60,
        )

    raise PermissionError("需要 root 權限（sudo -n 不可用且找不到 pkexec）")


def handle_manual_action(action, crash_dir_override=None):
    """執行手動 start / stop / toggle 操作並同步 VELOS_PROXY。"""
    crash_dir = find_shellcrash_dir(crash_dir_override)
    if not crash_dir:
        print("找不到 ShellCrash 安裝目錄（未找到 start.sh）。", file=sys.stderr)
        return 1

    cfg = load_shellcrash_config(crash_dir)
    if action == "toggle":
        state, _, _ = get_effective_proxy_state(cfg)
        action = "stop" if state == "On" else "start"

    if action == "start":
        running = is_shellcrash_running()
        if not running:
            try:
                run_shellcrash_action(crash_dir, "start")
            except PermissionError as e:
                print(str(e), file=sys.stderr)
                return 1
            _wait_api_and_ensure_rule(cfg, timeout_s=5.0)
            sync_velos_proxy_env("On")
            print("已啟動 ShellCrash（規則模式 + TUN）[VELOS_PROXY=On]")
        else:
            try:
                cur_cfg = mihomo_http_request(cfg["db_port"], cfg["secret"], "GET", "/configs")
                cur_mode = cur_cfg.get("mode") if isinstance(cur_cfg, dict) else None
                if cur_mode and cur_mode.lower() != "rule":
                    mihomo_http_request(cfg["db_port"], cfg["secret"], "PATCH", "/configs", {"mode": "rule"})
            except Exception:
                pass
            sync_velos_proxy_env("On")
            print("ShellCrash 已在運行並確認為 rule 模式 [VELOS_PROXY=On]")
        return 0

    if action == "stop":
        if is_shellcrash_running():
            try:
                run_shellcrash_action(crash_dir, "stop")
            except PermissionError as e:
                print(str(e), file=sys.stderr)
                return 1
            sync_velos_proxy_env("Off")
            print("已停止 ShellCrash（已恢復直連）[VELOS_PROXY=Off]")
        else:
            sync_velos_proxy_env("Off")
            print("ShellCrash 已處於停止狀態 [VELOS_PROXY=Off]")
        return 0

    print(f"未知操作: {action}", file=sys.stderr)
    return 1


def _find_tray_icons():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    candidates = [
        os.path.expanduser("~/.config/niri/assets"),
        os.path.join(os.path.dirname(script_dir), "assets"),
    ]
    for base in candidates:
        on_path = os.path.join(base, "proxy-on.png")
        off_path = os.path.join(base, "proxy-off.png")
        if os.path.isfile(on_path) and os.path.isfile(off_path):
            return on_path, off_path
    return None, None


def run_tray(crash_dir_override=None):
    """啟動 PySide6 + D-Bus 系統托盤常駐程式，點擊切換並即時監聽外部狀態變更。"""
    if os.geteuid() == 0:
        print("托盤程式不可直接以 root 身分運行，請在桌面使用者會話中執行。", file=sys.stderr)
        return 1

    runtime_dir = os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}"
    os.makedirs(runtime_dir, exist_ok=True)
    lock_path = os.path.join(runtime_dir, "velos-proxy-tray.lock")
    lock_fd = os.open(lock_path, os.O_CREAT | os.O_RDWR, 0o600)
    try:
        fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        os.close(lock_fd)
        print("托盤已在運行中。")
        return 0

    from PySide6.QtCore import QObject, QTimer, Signal
    from PySide6.QtGui import QAction, QIcon
    from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

    crash_dir = find_shellcrash_dir(crash_dir_override)
    if not crash_dir:
        os.close(lock_fd)
        print("找不到 ShellCrash 安裝目錄。", file=sys.stderr)
        return 1
    cfg = load_shellcrash_config(crash_dir)
    on_icon_path, off_icon_path = _find_tray_icons()

    app = QApplication(["velos-proxy-tray"])
    app.setQuitOnLastWindowClosed(False)

    icon_on = QIcon(on_icon_path) if on_icon_path else QIcon.fromTheme("network-vpn")
    icon_off = QIcon(off_icon_path) if off_icon_path else QIcon.fromTheme("network-offline")

    class TrayBridge(QObject):
        refresh_requested = Signal()
        action_finished = Signal(bool, str)

    bridge = TrayBridge()
    tray = QSystemTrayIcon(icon_off, app)
    menu = QMenu()

    status_action = QAction("ShellCrash 代理：檢測中...", menu)
    status_action.setEnabled(False)
    toggle_action = QAction("切換代理狀態", menu)
    auto_action = QAction("自動檢測並切換", menu)
    panel_action = QAction("打開控制面板 (Zashboard)", menu)
    quit_action = QAction("退出托盤", menu)

    menu.addAction(status_action)
    menu.addSeparator()
    menu.addAction(toggle_action)
    menu.addAction(auto_action)
    menu.addAction(panel_action)
    menu.addSeparator()
    menu.addAction(quit_action)
    tray.setContextMenu(menu)

    state_box = {"last_state": None, "last_mode": None, "last_running": None, "busy": False}

    def update_ui(state, running, mode):
        is_on = state == "On"
        tray.setIcon(icon_on if is_on else icon_off)
        mode_text = mode if mode else ("rule" if is_on else "直連")
        if running and is_on:
            label = f"ShellCrash 代理：開啟 ({mode_text})"
        elif running and not is_on:
            label = "ShellCrash 代理：關閉 (direct)"
        else:
            label = "ShellCrash 代理：關閉 (直連)"
        status_action.setText(label)
        tray.setToolTip(f"{label}\n點擊切換狀態")
        toggle_action.setText("關閉代理 (直連)" if is_on else "開啟代理 (規則模式)")
        panel_action.setEnabled(running)

    def refresh_state(force_sync=False):
        nonlocal cfg
        cfg = load_shellcrash_config(crash_dir)
        state, running, mode = get_effective_proxy_state(cfg)
        changed = (
            force_sync
            or state != state_box["last_state"]
            or running != state_box["last_running"]
            or mode != state_box["last_mode"]
        )
        if changed:
            state_box["last_state"] = state
            state_box["last_running"] = running
            state_box["last_mode"] = mode
            update_ui(state, running, mode)
            sync_velos_proxy_env(state, update_session_env=True)

    def run_bg_action(cmd_args):
        if state_box["busy"]:
            return
        state_box["busy"] = True
        toggle_action.setEnabled(False)
        auto_action.setEnabled(False)
        tray.setToolTip("ShellCrash 代理：切換中...")

        def _worker():
            try:
                res = run_privileged_self(cmd_args)
                ok = res.returncode == 0
                msg = (res.stdout if ok else (res.stderr or res.stdout)).strip()
            except Exception as e:
                ok = False
                msg = str(e)
            bridge.action_finished.emit(ok, msg)

        threading.Thread(target=_worker, daemon=True).start()

    def on_action_finished(ok, msg):
        state_box["busy"] = False
        toggle_action.setEnabled(True)
        auto_action.setEnabled(True)
        refresh_state(force_sync=True)
        if not ok and msg:
            tray.showMessage("ShellCrash 切換失敗", msg, QSystemTrayIcon.MessageIcon.Warning, 4000)

    def on_toggle():
        if state_box["busy"]:
            return
        cur_state, _, _ = get_effective_proxy_state(cfg)
        run_bg_action(["--stop"] if cur_state == "On" else ["--start"])

    def on_auto():
        run_bg_action(["--once"])

    def on_open_panel():
        url = f"http://127.0.0.1:{cfg['db_port']}/ui"
        if shutil.which("xdg-open"):
            subprocess.Popen(
                ["xdg-open", url],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                start_new_session=True,
            )

    def on_activated(reason):
        if reason == QSystemTrayIcon.ActivationReason.Trigger:
            on_toggle()

    bridge.refresh_requested.connect(lambda: refresh_state(force_sync=False))
    bridge.action_finished.connect(on_action_finished)
    toggle_action.triggered.connect(on_toggle)
    auto_action.triggered.connect(on_auto)
    panel_action.triggered.connect(on_open_panel)
    quit_action.triggered.connect(app.quit)
    tray.activated.connect(on_activated)

    # 監聽 systemd 系統級 shellcrash.service 狀態變更，即時刷新托盤與 VELOS_PROXY
    def _dbus_listener():
        try:
            import dbus
            from dbus.mainloop.glib import DBusGMainLoop
            from gi.repository import GLib

            DBusGMainLoop(set_as_default=True)
            bus = dbus.SystemBus()
            unit_path = "/org/freedesktop/systemd1/unit/shellcrash_2eservice"

            def _on_props_changed(*_args, **_kwargs):
                bridge.refresh_requested.emit()

            def _on_job_removed(_job_id, _job_path, unit_name, _result):
                if str(unit_name) == "shellcrash.service":
                    bridge.refresh_requested.emit()

            bus.add_signal_receiver(
                _on_props_changed,
                signal_name="PropertiesChanged",
                dbus_interface="org.freedesktop.DBus.Properties",
                path=unit_path,
            )
            bus.add_signal_receiver(
                _on_job_removed,
                signal_name="JobRemoved",
                dbus_interface="org.freedesktop.systemd1.Manager",
                path="/org/freedesktop/systemd1",
            )
            GLib.MainLoop().run()
        except Exception:
            pass

    threading.Thread(target=_dbus_listener, daemon=True).start()

    # 輕量輪詢：補捉直接操作 CrashCore / Zashboard 切換 mode 等非 systemd 事件
    poll_timer = QTimer(app)
    poll_timer.setInterval(1500)
    poll_timer.timeout.connect(lambda: refresh_state(force_sync=False))
    poll_timer.start()

    def _sig_handler(*_args):
        app.quit()

    signal.signal(signal.SIGINT, _sig_handler)
    signal.signal(signal.SIGTERM, _sig_handler)

    refresh_state(force_sync=True)
    tray.show()
    try:
        return app.exec()
    finally:
        tray.hide()
        try:
            fcntl.flock(lock_fd, fcntl.LOCK_UN)
        except OSError:
            pass
        os.close(lock_fd)


def apply_auto_mode(dry_run=False, crash_dir_override=None):
    crash_dir = find_shellcrash_dir(crash_dir_override)
    if not crash_dir:
        print("找不到 ShellCrash 安裝目錄（未找到 start.sh），跳過。", file=sys.stderr)
        return 1

    cfg = load_shellcrash_config(crash_dir)
    if not is_network_connected(routing_mark=cfg["routing_mark"]):
        state, _, _ = get_effective_proxy_state(cfg)
        if not dry_run:
            sync_velos_proxy_env(state)
        print("網路未連接，維持目前 ShellCrash 狀態。")
        return 0

    running = is_shellcrash_running()
    cur_mode = None
    if running:
        try:
            cur_cfg = mihomo_http_request(cfg["db_port"], cfg["secret"], "GET", "/configs")
            if isinstance(cur_cfg, dict):
                cur_mode = cur_cfg.get("mode")
        except Exception:
            cur_mode = None

    google_ok = can_reach_google_direct(running, cfg)

    if google_ok:
        if running:
            if dry_run:
                print("[dry-run] 可直連 Google -> 將停止 ShellCrash（清理 TUN 與防火牆規則，恢復直連）")
                return 0
            try:
                run_shellcrash_action(crash_dir, "stop")
            except PermissionError as e:
                print(str(e), file=sys.stderr)
                return 1
            sync_velos_proxy_env("Off")
            print("可直連 Google -> 已停止 ShellCrash（清理 TUN 與防火牆規則，恢復直連）[VELOS_PROXY=Off]")
        else:
            if not dry_run:
                sync_velos_proxy_env("Off")
            print("可直連 Google -> ShellCrash 已處於停止狀態（直連）[狀態未變, VELOS_PROXY=Off]")
        return 0

    # 網路已連接但無法直連 Google
    if not running:
        if dry_run:
            print("[dry-run] 網路已連接但無法直連 Google -> 將啟動 ShellCrash（規則模式 + TUN）")
            return 0
        try:
            run_shellcrash_action(crash_dir, "start")
        except PermissionError as e:
            print(str(e), file=sys.stderr)
            return 1
        _wait_api_and_ensure_rule(cfg, timeout_s=5.0)
        sync_velos_proxy_env("On")
        print("網路已連接但無法直連 Google -> 已啟動 ShellCrash（規則模式 + TUN）[VELOS_PROXY=On]")
    elif cur_mode and cur_mode.lower() != "rule":
        if dry_run:
            print(f"[dry-run] 網路已連接但無法直連 Google -> 將把 ShellCrash 由 {cur_mode} 切回 rule 模式")
            return 0
        mihomo_http_request(cfg["db_port"], cfg["secret"], "PATCH", "/configs", {"mode": "rule"})
        sync_velos_proxy_env("On")
        print(f"網路已連接但無法直連 Google -> 已將 ShellCrash 切回 rule 模式 (原: mode={cur_mode}) [VELOS_PROXY=On]")
    else:
        if not dry_run:
            sync_velos_proxy_env("On")
        mode_note = cur_mode if cur_mode else "未知"
        print(f"網路已連接但無法直連 Google -> ShellCrash 已在運行（mode={mode_note}）[狀態未變, VELOS_PROXY=On]")
    return 0


def main():
    parser = argparse.ArgumentParser(description="根據網路連通性自動啟停 root 下的 ShellCrash 並提供系統托盤")
    parser.add_argument("--tray", action="store_true", help="啟動系統托盤常駐圖示")
    parser.add_argument("--once", action="store_true", help="僅執行一次自動檢測並結束（不啟動托盤）")
    parser.add_argument("--no-tray", action="store_true", help="自動檢測後不啟動系統托盤")
    parser.add_argument("--start", action="store_true", help="手動啟動 ShellCrash（rule + TUN）")
    parser.add_argument("--stop", action="store_true", help="手動停止 ShellCrash（直連）")
    parser.add_argument("--toggle", action="store_true", help="手動切換 ShellCrash 開關狀態")
    parser.add_argument("--status", action="store_true", help="顯示並同步目前 VELOS_PROXY 狀態")
    parser.add_argument("--watch", action="store_true", help="持續監聽網路狀態變化並自動切換")
    parser.add_argument("--interval", type=float, default=30.0, help="--watch 模式下的檢查間隔秒數（預設 30）")
    parser.add_argument("--dry-run", action="store_true", help="僅檢測並輸出預期操作，不實際啟停 ShellCrash")
    parser.add_argument("--crash-dir", default=None, help="手動指定 ShellCrash 安裝目錄")
    parser.add_argument("--wait-mihomo", type=float, default=None, help="相容保留參數（ShellCrash 模式下忽略）")
    args = parser.parse_args()

    if args.tray:
        return run_tray(crash_dir_override=args.crash_dir)

    if args.status:
        crash_dir = find_shellcrash_dir(args.crash_dir)
        if not crash_dir:
            print("VELOS_PROXY=Off (找不到 ShellCrash 目錄)")
            return 1
        cfg = load_shellcrash_config(crash_dir)
        state, running, mode = get_effective_proxy_state(cfg)
        sync_velos_proxy_env(state)
        print(f"VELOS_PROXY={state} (running={running}, mode={mode or 'none'})")
        return 0

    if args.start:
        return handle_manual_action("start", crash_dir_override=args.crash_dir)
    if args.stop:
        return handle_manual_action("stop", crash_dir_override=args.crash_dir)
    if args.toggle:
        return handle_manual_action("toggle", crash_dir_override=args.crash_dir)

    if args.watch:
        while True:
            try:
                apply_auto_mode(dry_run=args.dry_run, crash_dir_override=args.crash_dir)
            except Exception as e:
                print(f"檢查失敗: {e}", file=sys.stderr)
            time.sleep(args.interval)

    if args.dry_run or args.once or args.no_tray:
        return apply_auto_mode(dry_run=args.dry_run, crash_dir_override=args.crash_dir)

    rc = apply_auto_mode(dry_run=False, crash_dir_override=args.crash_dir)
    if rc != 0 and os.geteuid() != 0 and os.path.isfile(ROOT_INSTALLED_SCRIPT) and os.access(ROOT_INSTALLED_SCRIPT, os.X_OK):
        res = subprocess.run(["sudo", "-n", ROOT_INSTALLED_SCRIPT, "--once"])
        rc = res.returncode
    ensure_tray_running(crash_dir_override=args.crash_dir)
    return rc


if __name__ == "__main__":
    sys.exit(main())

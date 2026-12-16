#!/usr/bin/env python3
"""VelLoader 圖形化設定後端控制器。

功能：
1. state: 輸出目前 vel-loader-startup-list.json、Material You 主題色票、本地腳本清單與系統級 root 腳本同步狀態 (JSON)。
2. save: 讀取 GUI 編輯後的 JSON，若有新增/移除系統級 (root) 腳本需求，透過 pkexec 授權同步至 /usr/local/libexec/vel-loader 與 /etc/sudoers.d/vel-loader，再儲存設定檔。
3. update-script: 針對已註冊在系統級目錄中的同名腳本，透過 pkexec 授權後從本地腳本覆寫更新（並同步 sudoers）。
"""

import getpass
import hashlib
import json
import os
import re
import shlex
import shutil
import subprocess
import sys

CONFIG_PATH = os.path.expanduser("~/.config/niri/configs/vel-loader-startup-list.json")
SCRIPTS_DIR = os.path.expanduser("~/.config/niri/scripts")
ROOT_SCRIPT_DIR = "/usr/local/libexec/vel-loader"
SUDOERS_PATH = "/etc/sudoers.d/vel-loader"
DMS_COLORS_PATHS = (
    os.path.expanduser("~/.cache/DankMaterialShell/dms-colors.json"),
    os.path.expanduser("~/.cache/dms/dms-colors.json"),
)
SAFE_NAME_RE = re.compile(r"^[A-Za-z0-9._-]+$")

# 備援 Material You 暖色調色票（當系統尚未產生 dms-colors.json 時使用）
FALLBACK_COLORS = {
    "mode": "light",
    "light": {
        "background": "#fff8f5",
        "surface": "#fff8f5",
        "surface_container_lowest": "#ffffff",
        "surface_container_low": "#fff1e9",
        "surface_container": "#fdeadf",
        "surface_container_high": "#f8e5d8",
        "surface_container_highest": "#f4ded1",
        "surface_variant": "#f4ded1",
        "primary": "#865328",
        "on_primary": "#fff7f4",
        "primary_container": "#ffbb86",
        "on_primary_container": "#63370d",
        "secondary": "#755945",
        "on_secondary": "#fff7f4",
        "secondary_container": "#ffdcc3",
        "on_secondary_container": "#664c38",
        "tertiary": "#666029",
        "tertiary_container": "#fff6af",
        "on_tertiary_container": "#635d26",
        "on_surface": "#3d3027",
        "on_surface_variant": "#6b5c51",
        "outline": "#88776c",
        "outline_variant": "#c2aea2",
        "error": "#a73b21",
        "on_error": "#fff7f6",
        "error_container": "#fd795a",
        "on_error_container": "#6e1400",
    },
    "dark": {
        "background": "#130d09",
        "surface": "#130d09",
        "surface_container_lowest": "#0d0906",
        "surface_container_low": "#19120c",
        "surface_container": "#211811",
        "surface_container_high": "#281e16",
        "surface_container_highest": "#2f231b",
        "surface_variant": "#2f231b",
        "primary": "#f3bb91",
        "on_primary": "#5c3718",
        "primary_container": "#724928",
        "on_primary_container": "#ffddc5",
        "secondary": "#e3c0a6",
        "on_secondary": "#533b28",
        "secondary_container": "#4e3624",
        "on_secondary_container": "#dcb89f",
        "tertiary": "#fff9e5",
        "tertiary_container": "#f6eda8",
        "on_tertiary_container": "#5d5822",
        "on_surface": "#f7e1d4",
        "on_surface_variant": "#bba79b",
        "outline": "#837267",
        "outline_variant": "#53453b",
        "error": "#f97758",
        "on_error": "#450900",
        "error_container": "#85230a",
        "on_error_container": "#ff9b82",
    },
}


# 透過 pkexec 以 root 執行：安全寫入/刪除系統級腳本並更新 /etc/sudoers.d/vel-loader
PRIVILEGED_SYNC_PY = r'''
import json, os, re, shutil, subprocess, sys, tempfile

ROOT_DIR = sys.argv[1]
SUDOERS_PATH = sys.argv[2]
TARGET_USER = sys.argv[3]
OPS = json.loads(sys.argv[4])
SAFE_RE = re.compile(r"^[A-Za-z0-9._-]+$")

if not SAFE_RE.match(TARGET_USER):
    raise SystemExit("Invalid username")

os.makedirs(ROOT_DIR, mode=0o755, exist_ok=True)
os.chown(ROOT_DIR, 0, 0)
os.chmod(ROOT_DIR, 0o755)

for op in OPS:
    action = op.get("action")
    name = op.get("name", "")
    if not SAFE_RE.match(name):
        raise SystemExit(f"Unsafe script name: {name}")
    dest = os.path.join(ROOT_DIR, name)
    if action == "install":
        src = op.get("src", "")
        if not src or not os.path.isfile(src):
            raise SystemExit(f"Source file not found: {src}")
        fd, tmp_path = tempfile.mkstemp(prefix=".tmp-", dir=ROOT_DIR)
        try:
            with os.fdopen(fd, "wb") as dst_f, open(src, "rb") as src_f:
                shutil.copyfileobj(src_f, dst_f)
            os.chown(tmp_path, 0, 0)
            os.chmod(tmp_path, 0o755)
            os.replace(tmp_path, dest)
        except Exception:
            if os.path.exists(tmp_path):
                os.unlink(tmp_path)
            raise
    elif action == "remove":
        if os.path.exists(dest):
            os.unlink(dest)

installed = sorted(
    f for f in os.listdir(ROOT_DIR)
    if SAFE_RE.match(f) and os.path.isfile(os.path.join(ROOT_DIR, f))
)

if installed:
    lines = [
        "# Managed by VelLoader Config GUI - do not edit manually",
    ]
    for fname in installed:
        full_path = os.path.join(ROOT_DIR, fname)
        lines.append(f"{TARGET_USER} ALL=(root) NOPASSWD: {full_path}")
    content = "\n".join(lines) + "\n"
    sudoers_dir = os.path.dirname(SUDOERS_PATH)
    fd, tmp_sudoers = tempfile.mkstemp(prefix=".vel-loader-", dir=sudoers_dir)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(content)
        os.chown(tmp_sudoers, 0, 0)
        os.chmod(tmp_sudoers, 0o440)
        chk = subprocess.run(["visudo", "-c", "-f", tmp_sudoers], capture_output=True, text=True)
        if chk.returncode != 0:
            raise SystemExit(f"visudo validation failed: {chk.stderr}")
        os.replace(tmp_sudoers, SUDOERS_PATH)
    except Exception:
        if os.path.exists(tmp_sudoers):
            os.unlink(tmp_sudoers)
        raise
else:
    if os.path.exists(SUDOERS_PATH):
        os.unlink(SUDOERS_PATH)
'''


def strip_json_comments(text):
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


def load_raw_config():
    if not os.path.exists(CONFIG_PATH):
        return {
            "default_timeout_ms": 30000,
            "close_unexpected_windows": True,
            "steps": [],
        }
    with open(CONFIG_PATH, "r", encoding="utf-8") as f:
        return json.loads(strip_json_comments(f.read()))


def load_theme():
    mode = FALLBACK_COLORS["mode"]
    palette = dict(FALLBACK_COLORS[mode])
    for path in DMS_COLORS_PATHS:
        if os.path.exists(path):
            try:
                with open(path, "r", encoding="utf-8") as f:
                    data = json.load(f)
                m = data.get("mode", "light")
                if m not in ("light", "dark"):
                    m = "light"
                colors = data.get("colors", {}).get(m, {})
                if colors:
                    mode = m
                    base = dict(FALLBACK_COLORS[m])
                    base.update(colors)
                    palette = base
                    break
            except Exception:
                pass
    palette["mode"] = mode
    return palette


def file_sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def expand_path(p):
    return os.path.expanduser(os.path.expandvars(p)) if p else ""


def compact_tilde(p):
    home = os.path.expanduser("~")
    if p == home:
        return "~"
    if p.startswith(home + "/"):
        return "~/" + p[len(home) + 1 :]
    return p


def parse_cmd(cmd):
    if isinstance(cmd, list):
        return [str(x) for x in cmd if str(x) != ""]
    if isinstance(cmd, str) and cmd.strip():
        try:
            return shlex.split(cmd)
        except ValueError:
            return cmd.split()
    return []


def guess_local_script(script_name):
    if not script_name:
        return ""
    candidate = os.path.join(SCRIPTS_DIR, script_name)
    if os.path.isfile(candidate):
        return compact_tilde(candidate)
    return ""


def list_local_scripts():
    res = []
    if not os.path.isdir(SCRIPTS_DIR):
        return res
    for fname in sorted(os.listdir(SCRIPTS_DIR)):
        if fname.startswith(".") or fname == "__pycache__":
            continue
        if fname in ("vel_loader.py", "vel_loader_cfg_ctl.py", "VelLoader.qml", "VelSplash.qml", "VelLoaderConfig.qml"):
            continue
        full = os.path.join(SCRIPTS_DIR, fname)
        if os.path.isfile(full):
            res.append({
                "name": fname,
                "path": compact_tilde(full),
                "root_exists": os.path.isfile(os.path.join(ROOT_SCRIPT_DIR, fname)),
            })
    return res


def inspect_task_script(task):
    cmd_list = parse_cmd(task.get("command", []))
    source_script = task.get("source_script", "")
    run_as_root = False
    trailing_args = []
    script_name = ""

    if (
        len(cmd_list) >= 3
        and os.path.basename(cmd_list[0]) == "sudo"
        and cmd_list[1] == "-n"
        and cmd_list[2].startswith(ROOT_SCRIPT_DIR + "/")
    ):
        run_as_root = True
        script_name = os.path.basename(cmd_list[2])
        trailing_args = cmd_list[3:]
        if not source_script:
            source_script = guess_local_script(script_name)
    elif cmd_list and cmd_list[0].startswith(ROOT_SCRIPT_DIR + "/"):
        script_name = os.path.basename(cmd_list[0])
        trailing_args = cmd_list[1:]
        if not source_script:
            source_script = guess_local_script(script_name)
    elif cmd_list:
        first = cmd_list[0]
        expanded = expand_path(first)
        if not source_script and (os.path.sep in first or first.startswith("~")) and os.path.isfile(expanded):
            source_script = first
        if source_script:
            script_name = os.path.basename(expand_path(source_script))
            trailing_args = cmd_list[1:]

    if not script_name and source_script:
        script_name = os.path.basename(expand_path(source_script))

    valid_name = bool(script_name and SAFE_NAME_RE.match(script_name))
    root_path = os.path.join(ROOT_SCRIPT_DIR, script_name) if valid_name else ""
    root_exists = bool(root_path and os.path.isfile(root_path))

    local_expanded = expand_path(source_script)
    local_exists = bool(local_expanded and os.path.isfile(local_expanded))

    needs_update = False
    if root_exists and local_exists:
        try:
            needs_update = file_sha256(local_expanded) != file_sha256(root_path)
        except OSError:
            needs_update = False

    can_register_root = bool(valid_name and (local_exists or root_exists))

    if run_as_root and source_script:
        display_cmd_list = [source_script] + trailing_args
    else:
        display_cmd_list = cmd_list

    return {
        "run_as_root": run_as_root,
        "source_script": source_script,
        "script_name": script_name,
        "root_path": root_path,
        "root_exists": root_exists,
        "local_exists": local_exists,
        "needs_update": needs_update,
        "can_register_root": can_register_root,
        "display_command": shlex.join(display_cmd_list) if display_cmd_list else "",
    }


def normalize_task(spec):
    meta = inspect_task_script(spec)
    layers = list(spec.get("layers", []))
    if spec.get("layer") and spec["layer"] not in layers:
        layers.insert(0, spec["layer"])

    if "wait" in spec:
        wait_mode = spec["wait"]
    elif layers:
        wait_mode = "layer"
    elif spec.get("silent", spec.get("slient", spec.get("close_window", False))):
        wait_mode = "window"
    else:
        wait_mode = "exit"

    has_silent = any(k in spec for k in ("silent", "slient", "close_window"))
    silent = bool(spec.get("silent", spec.get("slient", spec.get("close_window", wait_mode == "window"))))
    if not has_silent and wait_mode == "window":
        silent = True

    kill_val = spec.get("kill_existing")
    if kill_val is True:
        kill_mode = "true"
    elif kill_val is False:
        kill_mode = "false"
    else:
        kill_mode = "auto"

    match_val = spec.get("match", "")
    if isinstance(match_val, list):
        match_text = ", ".join(str(x) for x in match_val if x)
    else:
        match_text = str(match_val or "")

    return {
        "name": str(spec.get("name", "")),
        "enabled": bool(spec.get("enabled", True)),
        "command_text": meta["display_command"],
        "raw_command": parse_cmd(spec.get("command", [])),
        "wait": wait_mode,
        "silent": silent,
        "layers_text": ", ".join(str(x) for x in layers if x),
        "timeout_ms": "" if spec.get("timeout_ms") is None else str(spec.get("timeout_ms")),
        "kill_mode": kill_mode,
        "match_text": match_text,
        "run_as_root": meta["run_as_root"],
        "source_script": meta["source_script"],
        "script_name": meta["script_name"],
        "root_path": meta["root_path"],
        "root_exists": meta["root_exists"],
        "local_exists": meta["local_exists"],
        "needs_update": meta["needs_update"],
        "can_register_root": meta["can_register_root"],
    }


def build_state():
    cfg = load_raw_config()
    steps = []
    for raw in cfg.get("steps", []):
        if isinstance(raw, list):
            steps.append({
                "name": "群組步驟",
                "enabled": True,
                "single_style": False,
                "tasks": [normalize_task(t) for t in raw],
            })
        elif isinstance(raw, dict):
            if "group" in raw:
                steps.append({
                    "name": str(raw.get("name", "未命名步驟")),
                    "enabled": bool(raw.get("enabled", True)),
                    "single_style": False,
                    "tasks": [normalize_task(t) for t in raw.get("group", [])],
                })
            else:
                steps.append({
                    "name": str(raw.get("name", "單一任務")),
                    "enabled": bool(raw.get("enabled", True)),
                    "single_style": True,
                    "tasks": [normalize_task(raw)],
                })

    installed_root_scripts = []
    if os.path.isdir(ROOT_SCRIPT_DIR):
        try:
            installed_root_scripts = sorted(
                f for f in os.listdir(ROOT_SCRIPT_DIR)
                if os.path.isfile(os.path.join(ROOT_SCRIPT_DIR, f))
            )
        except OSError:
            pass

    return {
        "ok": True,
        "config_path": CONFIG_PATH,
        "root_dir": ROOT_SCRIPT_DIR,
        "theme": load_theme(),
        "default_timeout_ms": int(cfg.get("default_timeout_ms", 30000)),
        "close_unexpected_windows": bool(cfg.get("close_unexpected_windows", True)),
        "splash_qml": str(cfg.get("splash_qml", "")),
        "steps": steps,
        "local_scripts": list_local_scripts(),
        "installed_root_scripts": installed_root_scripts,
    }


def run_pkexec_sync(ops):
    if not ops:
        return True, ""
    user = getpass.getuser()
    cmd = [
        "pkexec",
        "/usr/bin/python3",
        "-c",
        PRIVILEGED_SYNC_PY,
        ROOT_SCRIPT_DIR,
        SUDOERS_PATH,
        user,
        json.dumps(ops, ensure_ascii=False),
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        err = proc.stderr.strip() or proc.stdout.strip() or f"pkexec exit code {proc.returncode}"
        if proc.returncode in (126, 127) and "dismissed" in err.lower():
            err = "使用者已取消授權"
        return False, err
    return True, ""


def serialize_task(t, ops, active_root_names):
    cmd_args = parse_cmd(t.get("command_text", ""))
    run_as_root = bool(t.get("run_as_root", False))
    source_script = str(t.get("source_script", "")).strip()

    if not source_script and cmd_args:
        cand = cmd_args[0]
        if cand.startswith(ROOT_SCRIPT_DIR + "/"):
            source_script = guess_local_script(os.path.basename(cand))
        elif os.path.isfile(expand_path(cand)):
            source_script = cand

    task_obj = {}
    if t.get("name", "").strip():
        task_obj["name"] = t["name"].strip()
    if t.get("enabled", True) is False:
        task_obj["enabled"] = False

    if run_as_root:
        if not cmd_args:
            raise ValueError(f"任務「{t.get('name') or '未命名'}」勾選了以 root 身分執行，但未填寫執行指令。")
        local_src = source_script or cmd_args[0]
        expanded_src = expand_path(local_src)
        script_name = os.path.basename(expanded_src)
        if not SAFE_NAME_RE.match(script_name):
            raise ValueError(f"系統級腳本檔名不支援特殊字元：{script_name}")
        root_dest = os.path.join(ROOT_SCRIPT_DIR, script_name)

        # 若從未安裝過，須經 pkexec 授權複製到系統級目錄
        if not os.path.isfile(root_dest):
            if not os.path.isfile(expanded_src):
                raise ValueError(f"找不到本地腳本檔案：{local_src}")
            ops.append({"action": "install", "src": expanded_src, "name": script_name})

        active_root_names.add(script_name)
        trailing = cmd_args[1:] if cmd_args[0] != "sudo" else (cmd_args[3:] if len(cmd_args) >= 3 else [])
        task_obj["command"] = ["sudo", "-n", root_dest] + trailing
        if local_src and not local_src.startswith(ROOT_SCRIPT_DIR + "/"):
            task_obj["source_script"] = compact_tilde(expanded_src)
    else:
        if cmd_args:
            # 若取消勾選 root，還原成原本的本地腳本指令
            if (
                len(cmd_args) >= 3
                and os.path.basename(cmd_args[0]) == "sudo"
                and cmd_args[1] == "-n"
                and cmd_args[2].startswith(ROOT_SCRIPT_DIR + "/")
            ):
                trailing = cmd_args[3:]
                local_cmd = source_script or guess_local_script(os.path.basename(cmd_args[2])) or cmd_args[2]
                task_obj["command"] = [local_cmd] + trailing
            else:
                task_obj["command"] = cmd_args

    wait_mode = t.get("wait", "exit")
    task_obj["wait"] = wait_mode

    layers = [x.strip() for x in str(t.get("layers_text", "")).split(",") if x.strip()]
    if len(layers) == 1:
        task_obj["layer"] = layers[0]
    elif len(layers) > 1:
        task_obj["layers"] = layers

    if wait_mode == "window" or bool(t.get("silent", False)):
        task_obj["silent"] = bool(t.get("silent", False))

    timeout_str = str(t.get("timeout_ms", "")).strip()
    if timeout_str:
        val = int(timeout_str)
        if val > 0:
            task_obj["timeout_ms"] = val

    kill_mode = t.get("kill_mode", "auto")
    if kill_mode == "true":
        task_obj["kill_existing"] = True
    elif kill_mode == "false":
        task_obj["kill_existing"] = False

    matches = [x.strip() for x in str(t.get("match_text", "")).split(",") if x.strip()]
    if len(matches) == 1:
        task_obj["match"] = matches[0]
    elif len(matches) > 1:
        task_obj["match"] = matches

    return task_obj


def handle_save(payload_json):
    payload = json.loads(payload_json)
    old_cfg = load_raw_config()

    new_cfg = {}
    if "_comment" in old_cfg:
        new_cfg["_comment"] = old_cfg["_comment"]
    new_cfg["default_timeout_ms"] = max(1000, int(payload.get("default_timeout_ms", 30000)))
    new_cfg["close_unexpected_windows"] = bool(payload.get("close_unexpected_windows", True))
    splash_qml = str(payload.get("splash_qml", "")).strip()
    if splash_qml:
        new_cfg["splash_qml"] = splash_qml

    ops = []
    active_root_names = set()
    serialized_steps = []

    for step in payload.get("steps", []):
        tasks = step.get("tasks", [])
        if not tasks:
            continue
        ser_tasks = [serialize_task(t, ops, active_root_names) for t in tasks]
        if step.get("single_style") and len(ser_tasks) == 1:
            st = ser_tasks[0]
            if not st.get("name") and step.get("name", "").strip():
                st["name"] = step["name"].strip()
            if step.get("enabled", True) is False:
                st["enabled"] = False
            serialized_steps.append(st)
        else:
            step_obj = {
                "name": str(step.get("name", "未命名步驟")).strip() or "未命名步驟",
            }
            if step.get("enabled", True) is False:
                step_obj["enabled"] = False
            step_obj["group"] = ser_tasks
            serialized_steps.append(step_obj)

    new_cfg["steps"] = serialized_steps

    # 檢查是否有原本已安裝在 ROOT_SCRIPT_DIR、但現在所有任務都不再使用的系統級腳本
    if os.path.isdir(ROOT_SCRIPT_DIR):
        for fname in sorted(os.listdir(ROOT_SCRIPT_DIR)):
            if SAFE_NAME_RE.match(fname) and os.path.isfile(os.path.join(ROOT_SCRIPT_DIR, fname)):
                if fname not in active_root_names:
                    ops.append({"action": "remove", "name": fname})

    if ops:
        ok, err = run_pkexec_sync(ops)
        if not ok:
            return {"ok": False, "error": f"授權失敗：{err}"}

    with open(CONFIG_PATH, "w", encoding="utf-8") as f:
        json.dump(new_cfg, f, ensure_ascii=False, indent=2)
        f.write("\n")

    state = build_state()
    state["message"] = "已授權同步系統級腳本並儲存設定" if ops else "設定已儲存"
    return state


def handle_update_script(local_path, script_name):
    expanded = expand_path(local_path)
    if not script_name:
        script_name = os.path.basename(expanded)
    if not SAFE_NAME_RE.match(script_name):
        return {"ok": False, "error": f"不合法的腳本名稱：{script_name}"}
    if not os.path.isfile(expanded):
        return {"ok": False, "error": f"找不到本地腳本：{local_path}"}
    root_dest = os.path.join(ROOT_SCRIPT_DIR, script_name)
    if not os.path.isfile(root_dest):
        return {"ok": False, "error": f"系統級目錄尚未註冊 {script_name}，請先勾選以 root 身分執行並套用。"}

    ok, err = run_pkexec_sync([{"action": "install", "src": expanded, "name": script_name}])
    if not ok:
        return {"ok": False, "error": f"更新授權失敗：{err}"}

    state = build_state()
    state["message"] = f"已授權更新系統級腳本：{script_name}"
    return state


def handle_import_script(selected_path=""):
    src = expand_path(selected_path) if selected_path else ""
    if not src:
        if not shutil.which("zenity"):
            return {"ok": False, "error": "找不到檔案選擇器 (zenity)"}
        proc = subprocess.run(
            [
                "zenity",
                "--file-selection",
                "--title=選擇要匯入至 scripts 的腳本",
                f"--filename={SCRIPTS_DIR}/",
            ],
            capture_output=True,
            text=True,
        )
        if proc.returncode != 0 or not proc.stdout.strip():
            return {"ok": True, "cancelled": True}
        src = proc.stdout.strip()

    if not os.path.isfile(src):
        return {"ok": False, "error": f"找不到選擇的檔案：{src}"}

    raw_name = os.path.basename(src)
    safe_name = raw_name if SAFE_NAME_RE.match(raw_name) else re.sub(r"[^A-Za-z0-9._-]+", "_", raw_name).strip("_")
    if not safe_name or not SAFE_NAME_RE.match(safe_name):
        return {"ok": False, "error": f"無法處理檔案名稱：{raw_name}"}

    os.makedirs(SCRIPTS_DIR, exist_ok=True)
    dest = os.path.join(SCRIPTS_DIR, safe_name)
    copied = os.path.realpath(src) != os.path.realpath(dest)
    if copied:
        shutil.copy2(src, dest)
    os.chmod(dest, 0o755)

    compact_dest = compact_tilde(dest)
    root_exists = os.path.isfile(os.path.join(ROOT_SCRIPT_DIR, safe_name))
    msg = (
        f"已複製腳本至 {compact_dest}（並授予執行權限）"
        if copied
        else f"已選擇腳本 {compact_dest}（並確認執行權限）"
    )
    return {
        "ok": True,
        "cancelled": False,
        "local_scripts": list_local_scripts(),
        "imported_script": {
            "name": safe_name,
            "path": compact_dest,
            "root_exists": root_exists,
        },
        "message": msg,
    }


def main():
    if len(sys.argv) < 2:
        print(json.dumps({"ok": False, "error": "missing action"}, ensure_ascii=False))
        return 1

    action = sys.argv[1]
    try:
        if action == "state":
            print(json.dumps(build_state(), ensure_ascii=False))
            return 0
        if action == "save":
            raw = sys.stdin.read() if len(sys.argv) < 3 else sys.argv[2]
            print(json.dumps(handle_save(raw), ensure_ascii=False))
            return 0
        if action == "update-script":
            local_path = sys.argv[2] if len(sys.argv) > 2 else ""
            script_name = sys.argv[3] if len(sys.argv) > 3 else ""
            print(json.dumps(handle_update_script(local_path, script_name), ensure_ascii=False))
            return 0
        if action == "import-script":
            chosen = sys.argv[2] if len(sys.argv) > 2 else ""
            print(json.dumps(handle_import_script(chosen), ensure_ascii=False))
            return 0
        print(json.dumps({"ok": False, "error": f"unknown action: {action}"}, ensure_ascii=False))
        return 1
    except Exception as e:
        print(json.dumps({"ok": False, "error": str(e)}, ensure_ascii=False))
        return 1


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""根據網路連通性自動切換 Mihomo Party 核心模式與虛擬網卡 (TUN) 狀態。

邏輯：
- 網路未連接：不做任何變更
- 網路已連接但無法直連 Google：設為規則模式 (rule) + 開啟虛擬網卡 (tun.enable = true)
- 網路已連接且可以直連 Google：設為直連模式 (direct) + 關閉虛擬網卡 (tun.enable = false)
"""

import argparse
import http.client
import json
import os
import re
import signal
import socket
import subprocess
import sys
import time
import urllib.error
import urllib.request
import concurrent.futures
from urllib.parse import urlparse


MIHOMO_PARTY_CONFIG = os.path.expanduser("~/.config/mihomo-party/config.yaml")
DOMESTIC_PROBE_TARGETS = (
    ("223.5.5.5", 53),
    ("223.6.6.6", 53),
    ("119.29.29.29", 53),
)
GOOGLE_PROBE_TARGETS = (
    ("142.250.190.78", 443),
    ("172.217.160.110", 443),
    ("8.8.8.8", 443),
)


class UnixHTTPConnection(http.client.HTTPConnection):
    def __init__(self, socket_path, timeout=5):
        super().__init__("localhost", timeout=timeout)
        self.socket_path = socket_path

    def connect(self):
        sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        sock.settimeout(self.timeout)
        sock.connect(self.socket_path)
        self.sock = sock


def find_mihomo_socket():
    """從運行中的 mihomo 核心行程取得 -ext-ctl-unix socket 路徑。"""
    try:
        entries = os.listdir("/proc")
    except OSError:
        return None

    candidates = []
    for entry in entries:
        if not entry.isdigit():
            continue
        try:
            with open(f"/proc/{entry}/cmdline", "rb") as f:
                args = [a.decode("utf-8", errors="ignore") for a in f.read().split(b"\x00") if a]
        except OSError:
            continue

        if not args or "mihomo" not in os.path.basename(args[0]).lower():
            continue
        for i, arg in enumerate(args):
            if arg == "-ext-ctl-unix" and i + 1 < len(args):
                sock_path = args[i + 1]
                if os.path.exists(sock_path):
                    candidates.append((int(entry), sock_path))

    # 優先回傳最新啟動的行程 socket
    candidates.sort(reverse=True)
    return candidates[0][1] if candidates else None


def mihomo_request(sock_path, method, path, payload=None):
    conn = UnixHTTPConnection(sock_path, timeout=5)
    try:
        headers = {}
        body = None
        if payload is not None:
            body = json.dumps(payload).encode("utf-8")
            headers["Content-Type"] = "application/json"
        conn.request(method, path, body=body, headers=headers)
        resp = conn.getresponse()
        raw = resp.read()
        if resp.status >= 400:
            raise RuntimeError(f"Mihomo API {method} {path} failed: {resp.status} {raw.decode('utf-8', 'ignore')}")
        return json.loads(raw.decode("utf-8")) if raw else None
    finally:
        conn.close()


def is_network_connected():
    if not has_default_route():
        return False
    return check_any_tcp(DOMESTIC_PROBE_TARGETS, timeout=1.2)


def _get_physical_bind_ip():
    """取得非 TUN / 虛擬網卡的實體介面 IPv4 位址，用於繞過 TUN 探測。"""
    virtual_prefixes = ("tun", "utun", "tap", "wg", "tailscale", "zt", "mihomo", "meta", "docker", "br-", "veth", "virbr")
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
            cidr = parts[3]
            ip_addr = cidr.split("/", 1)[0]
            if ip_addr:
                return ip_addr
    except Exception:
        pass
    return None


def _probe_tcp(host, port, timeout, bind_ip=None):
    try:
        af = socket.AF_INET6 if ":" in host else socket.AF_INET
        sock = socket.socket(af, socket.SOCK_STREAM)
        sock.settimeout(timeout)
        with sock:
            if bind_ip and af == socket.AF_INET:
                sock.bind((bind_ip, 0))
            sock.connect((host, port))
            return True
    except OSError:
        return False


def check_any_tcp(targets, timeout=1.5, bind_ip=None):
    """並行探測多個 IP:Port，只要任一最快連通即立刻回傳 True。"""
    if not targets:
        return False
    max_workers = len(targets)
    with concurrent.futures.ThreadPoolExecutor(max_workers=max_workers) as pool:
        futures = [pool.submit(_probe_tcp, host, port, timeout, bind_ip) for host, port in targets]
        try:
            for fut in concurrent.futures.as_completed(futures, timeout=timeout + 0.2):
                if fut.result():
                    return True
        except (concurrent.futures.TimeoutError, TimeoutError):
            pass
    return False


def can_reach_google_direct(sock_path, current_cfg):
    """繞過 TUN 測試底層實體網路是否能直連 Google。"""
    prev_mode = current_cfg.get("mode", "rule")
    switched_temp = False
    bind_ip = _get_physical_bind_ip()
    try:
        if prev_mode != "direct":
            mihomo_request(sock_path, "PATCH", "/configs", {"mode": "direct"})
            switched_temp = True
            time.sleep(0.1)
        return check_any_tcp(GOOGLE_PROBE_TARGETS, timeout=1.5, bind_ip=bind_ip)
    finally:
        if switched_temp:
            try:
                mihomo_request(sock_path, "PATCH", "/configs", {"mode": prev_mode})
            except Exception:
                pass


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


def load_mcp_settings():
    """從 Clash Party config.yaml 讀取 MCP 設定（不依賴 PyYAML）。"""
    if not os.path.exists(MIHOMO_PARTY_CONFIG):
        return False, 28765, ""
    enabled = False
    port = 28765
    token = ""
    try:
        with open(MIHOMO_PARTY_CONFIG, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                m_en = re.match(r"^mcpEnabled:\s*(true|false)\s*$", line.strip(), re.I)
                if m_en:
                    enabled = m_en.group(1).lower() == "true"
                m_port = re.match(r"^mcpPort:\s*(\d+)\s*$", line.strip())
                if m_port:
                    port = int(m_port.group(1))
                m_tok = re.match(r"^mcpToken:\s*['\"]?([^'\"\s]+)['\"]?\s*$", line.strip())
                if m_tok:
                    token = m_tok.group(1)
    except OSError:
        pass
    return enabled, port, token


def call_clash_party_mcp(port, token, method, args, confirm=False):
    """透過 Clash Party 內建 MCP HTTP 接口呼叫能力以同步 GUI 與托盤狀態。"""
    url = f"http://127.0.0.1:{port}/mcp"
    headers = {
        "Content-Type": "application/json",
        "Accept": "application/json, text/event-stream",
        "Authorization": f"Bearer {token}",
    }

    def _post(payload_dict):
        data = json.dumps(payload_dict).encode("utf-8")
        req = urllib.request.Request(url, data=data, headers=headers, method="POST")
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
        with opener.open(req, timeout=5) as resp:
            return resp.read().decode("utf-8", errors="ignore")

    _post({
        "jsonrpc": "2.0",
        "id": 1,
        "method": "initialize",
        "params": {
            "protocolVersion": "2024-11-05",
            "capabilities": {},
            "clientInfo": {"name": "mihomo_auto_mode", "version": "1.0"},
        },
    })
    return _post({
        "jsonrpc": "2.0",
        "id": 2,
        "method": "tools/call",
        "params": {
            "name": "call",
            "arguments": {"method": method, "args": args, "confirm": confirm},
        },
    })


def _find_mihomo_party_pids():
    """找出目前使用者的 Clash Party (mihomo-party) 行程 PID。"""
    uid = os.getuid()
    pids = []
    try:
        entries = os.listdir("/proc")
    except OSError:
        return pids

    for entry in entries:
        if not entry.isdigit():
            continue
        pid = int(entry)
        if pid == os.getpid():
            continue
        proc_dir = f"/proc/{pid}"
        try:
            if os.stat(proc_dir).st_uid != uid:
                continue
            with open(f"{proc_dir}/cmdline", "rb") as f:
                argv0 = f.read().split(b"\x00", 1)[0].decode("utf-8", errors="ignore")
        except OSError:
            continue
        if argv0 and os.path.basename(argv0).lower() == "mihomo-party":
            pids.append(pid)
    return pids


def restart_clash_party_externally():
    """從外部優雅終止並重新啟動 Clash Party，確保托盤圖示與選單同步。"""
    pids = _find_mihomo_party_pids()
    for pid in pids:
        try:
            os.kill(pid, signal.SIGTERM)
        except OSError:
            pass

    deadline = time.monotonic() + 5.0
    alive = [p for p in pids if os.path.exists(f"/proc/{p}")]
    while alive and time.monotonic() < deadline:
        time.sleep(0.1)
        alive = [p for p in alive if os.path.exists(f"/proc/{p}")]

    if alive:
        for pid in alive:
            try:
                os.kill(pid, signal.SIGKILL)
            except OSError:
                pass
        time.sleep(0.3)

    subprocess.Popen(
        ["mihomo-party"],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )


def _is_tcp_open(host, port):
    try:
        with socket.create_connection((host, port), timeout=0.5):
            return True
    except OSError:
        return False


def apply_auto_mode(wait_mihomo_s=15):
    mcp_enabled, mcp_port, mcp_token = load_mcp_settings()
    deadline = time.monotonic() + wait_mihomo_s
    sock_path = find_mihomo_socket()
    while time.monotonic() < deadline:
        mcp_ready = (not mcp_enabled) or _is_tcp_open("127.0.0.1", mcp_port)
        if sock_path and mcp_ready:
            break
        time.sleep(0.5)
        if not sock_path:
            sock_path = find_mihomo_socket()

    if not sock_path:
        print("找不到運行中的 mihomo 核心控制 socket，跳過。", file=sys.stderr)
        return 1

    if not is_network_connected():
        print("網路未連接，維持目前 Mihomo 狀態。")
        return 0

    cfg = mihomo_request(sock_path, "GET", "/configs")
    cur_mode = cfg.get("mode")
    cur_tun = bool(cfg.get("tun", {}).get("enable", False))

    google_ok = can_reach_google_direct(sock_path, cfg)
    if google_ok:
        target_mode, target_tun = "direct", False
        reason = "可直連 Google"
    else:
        target_mode, target_tun = "rule", True
        reason = "網路已連接但無法直連 Google"

    patch_body = {"mode": target_mode, "tun": {"enable": target_tun}}
    changed = (cur_mode != target_mode) or (cur_tun != target_tun)

    # 1. 優先透過 Clash Party MCP 同步持久化設定與托盤/UI 狀態
    mcp_synced = False
    relaunched = False
    if mcp_enabled and mcp_token:
        try:
            call_clash_party_mcp(mcp_port, mcp_token, "patchControledMihomoConfig", [patch_body])
            mcp_synced = True
        except Exception as e:
            print(f"警告: 透過 Clash Party MCP 同步 UI 失敗 ({e})，將僅更新核心。", file=sys.stderr)

    # 2. 立即套用至運行中的 Mihomo 核心
    mihomo_request(sock_path, "PATCH", "/configs", patch_body)

    # 3. 若狀態發生改變，從外部重啟 Clash Party 以刷新托盤選單與圖示
    if changed and mcp_synced:
        try:
            restart_clash_party_externally()
            relaunched = True
        except Exception as e:
            print(f"警告: 外部重啟 Clash Party 失敗 ({e})。", file=sys.stderr)

    if relaunched:
        sync_note = "已同步設定並重啟 Clash Party"
    elif mcp_synced:
        sync_note = "狀態未變，已同步 Clash Party UI"
    else:
        sync_note = "僅更新核心（若需托盤同步請在 Clash Party 開啟 MCP）"
    print(f"{reason} -> 已設定 mode={target_mode}, tun={target_tun} (原: mode={cur_mode}, tun={cur_tun}) [{sync_note}]")
    return 0


def main():
    parser = argparse.ArgumentParser(description="自動切換 Mihomo Party 模式與虛擬網卡")
    parser.add_argument("--wait-mihomo", type=float, default=15.0, help="等待 mihomo socket 就緒的秒數（預設 15）")
    parser.add_argument("--watch", action="store_true", help="持續監聽網路狀態變化並自動切換")
    parser.add_argument("--interval", type=float, default=30.0, help="--watch 模式下的檢查間隔秒數（預設 30）")
    args = parser.parse_args()

    if not args.watch:
        return apply_auto_mode(wait_mihomo_s=args.wait_mihomo)

    while True:
        try:
            apply_auto_mode(wait_mihomo_s=args.wait_mihomo)
        except Exception as e:
            print(f"檢查失敗: {e}", file=sys.stderr)
        time.sleep(args.interval)


if __name__ == "__main__":
    sys.exit(main())

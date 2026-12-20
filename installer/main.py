import sys
import os
import mmap
import time
import random
import signal
import json
import shutil
import unicodedata
import re
import threading
import subprocess
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from PySide6.QtCore import QObject, Signal, Slot, Property, QProcess, QProcessEnvironment, QTimer
from PySide6.QtGui import QFont, QFontDatabase, QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWebEngineQuick import QtWebEngineQuick

MIN_REQUIRED_BYTES = 32 * 1000 ** 3  # 32 GB (SI) 最低安裝空間門檻（系統安裝後約 21+ GB）


def _recommend_vtoy_gib(avail_bytes):
    # 預留 Ventoy EFI (32 MB) + exFAT 中繼資料/對齊開銷 (約 1 GB + 1%)
    usable_gib = int((avail_bytes * 0.99 - 1000 ** 3) // (1000 ** 3))
    for tier in (256, 128, 64, 32):
        if usable_gib >= tier:
            return tier
    return 32


def _format_size(size_bytes):
    if size_bytes >= 1000 ** 4:
        return f"{size_bytes / (1000 ** 4):.1f} TB"
    if size_bytes >= 1000 ** 3:
        return f"{size_bytes / (1000 ** 3):.1f} GB"
    if size_bytes >= 1000 ** 2:
        return f"{size_bytes / (1000 ** 2):.1f} MB"
    if size_bytes >= 1000:
        return f"{size_bytes / 1000:.1f} KB"
    return f"{size_bytes} B"


class InstallerBackend(QObject):
    disksChanged = Signal()
    usbDisksChanged = Signal()
    vtoyTargetsChanged = Signal()
    usbBenchmarkFinished = Signal(bool, float, float, str, str)
    partitionsChanged = Signal()
    networkStatusChanged = Signal()
    mirrorStatusChanged = Signal()
    wifiNetworksChanged = Signal()
    wifiConnectFinished = Signal(bool, str)
    bluetoothDevicesChanged = Signal()
    bluetoothActionFinished = Signal(bool, str)
    optionalComponentsChanged = Signal()
    timezoneDetected = Signal(str)
    progressChanged = Signal(int, str)
    logReceived = Signal(str)
    installFinished = Signal(bool, str)

    def __init__(self):
        super().__init__()
        self._disks = []
        self._usb_disks = []
        self._vtoy_targets = []
        self._partitions = []
        self._recommended_disk_index = 0
        self._network_ok = False
        self._network_state = "testing"
        self._wifi_networks = []
        self._wifi_scanning = False
        self._wifi_connecting = False
        self._bt_devices = []
        self._bt_scanning = False
        self._bt_busy = False
        self._arch_mirror_state = "idle"
        self._arch_mirror_desc = ""
        self._aur_mirror_state = "idle"
        self._aur_mirror_desc = ""
        self._github_mirror_state = "idle"
        self._github_mirror_desc = ""
        self._best_arch_mirror = ""
        self._best_aur_url = "https://aur.archlinux.org"
        self._best_github_mirror = ""
        self._optional_components = []
        self._optional_categories = []
        self._optional_loading = False
        self._optional_error = ""
        self._tz_detected = False
        self._is_live = os.environ.get("VELOS_LIVE_ISO") == "1"
        offline_flag = Path(__file__).resolve().parent.parent / "OFFLINE_MODE"
        self._offline_mode = offline_flag.is_file() or os.environ.get("VELOS_OFFLINE_MODE") == "1"
        self._process = None
        self._base_started = False
        self._base_done = False
        self._base_ok = True
        self._base_err = ""
        self._pending_config_json = None
        self._current_phase = "all"
        self._latest_percent = 0
        self._latest_status = ""
        self._log_buffer = []
        self.refresh_disks()
        self.refresh_partitions()
        self.refresh_vtoy_targets()
        if self._offline_mode:
            # 離線安裝版優先載入本地可選組件清單，同時仍執行網路與鏡像站檢測（連網時優先走線上方案）
            self.fetch_optional_components()
        self.check_network()

    @Property(bool, constant=True)
    def offlineMode(self):
        return self._offline_mode

    @Property(bool, constant=True)
    def isLiveMode(self):
        return self._is_live

    @Property(bool, constant=True)
    def testMode(self):
        return os.environ.get("VELOS_TEST_MODE") == "1"

    @Property(str, constant=True)
    def desktopLauncherMode(self):
        # 偵測是否由桌面啟動器透過 QEMU SMBIOS type 11 啟動 ("usb" / "vhd" / "")
        for p in ("/sys/firmware/dmi/entries/11-0/raw", "/sys/class/dmi/id/oem_strings"):
            try:
                if Path(p).exists():
                    raw = Path(p).read_bytes().decode("utf-8", errors="ignore")
                    if "VELOS_DESKTOP_MODE=vhd" in raw:
                        return "vhd"
                    if "VELOS_DESKTOP_MODE=usb" in raw:
                        return "usb"
            except Exception:
                pass
        return os.environ.get("VELOS_DESKTOP_MODE", "")

    @Property(str, constant=True)
    def buildVersion(self):
        ver_file = Path(__file__).resolve().parent.parent / "BUILD_VERSION"
        if ver_file.exists():
            return ver_file.read_text(encoding="utf-8").strip()
        return "Dev-Preview"

    @Property("QVariantList", notify=disksChanged)
    def disks(self):
        return self._disks

    @Property("QVariantList", notify=usbDisksChanged)
    def usbDisks(self):
        return self._usb_disks

    @Property("QVariantList", notify=vtoyTargetsChanged)
    def vtoyTargets(self):
        return self._vtoy_targets

    @Property("QVariantList", notify=optionalComponentsChanged)
    def optionalComponents(self):
        return self._optional_components

    @Property("QVariantList", notify=optionalComponentsChanged)
    def optionalCategories(self):
        return self._optional_categories

    @Property(bool, notify=optionalComponentsChanged)
    def optionalLoading(self):
        return self._optional_loading

    @Property(str, notify=optionalComponentsChanged)
    def optionalError(self):
        return self._optional_error

    @Property(int, notify=disksChanged)
    def recommendedDiskIndex(self):
        return self._recommended_disk_index

    @Property("QVariantList", notify=partitionsChanged)
    def partitions(self):
        return self._partitions

    @Property(int, constant=True)
    def minDiskGiB(self):
        return 32

    @Property(bool, notify=networkStatusChanged)
    def networkOk(self):
        return self._network_ok

    @Property(str, notify=mirrorStatusChanged)
    def networkState(self):
        return self._network_state

    @Property(str, notify=mirrorStatusChanged)
    def archMirrorState(self):
        return self._arch_mirror_state

    @Property(str, notify=mirrorStatusChanged)
    def archMirrorDesc(self):
        return self._arch_mirror_desc

    @Property(str, notify=mirrorStatusChanged)
    def aurMirrorState(self):
        return self._aur_mirror_state

    @Property(str, notify=mirrorStatusChanged)
    def aurMirrorDesc(self):
        return self._aur_mirror_desc

    @Property(str, notify=mirrorStatusChanged)
    def githubMirrorState(self):
        return self._github_mirror_state

    @Property(str, notify=mirrorStatusChanged)
    def githubMirrorDesc(self):
        return self._github_mirror_desc

    @Property(str, notify=mirrorStatusChanged)
    def bestArchMirror(self):
        return self._best_arch_mirror

    @Property(str, notify=mirrorStatusChanged)
    def bestAurUrl(self):
        return self._best_aur_url

    @Property(str, notify=mirrorStatusChanged)
    def bestGithubMirror(self):
        return self._best_github_mirror

    @Slot(result="QVariantList")
    def get_timezones(self):
        tz_list = []
        zone_dir = Path("/usr/share/zoneinfo")
        if zone_dir.exists():
            try:
                out = subprocess.check_output(["timedatectl", "list-timezones"], text=True)
                tz_list = [line.strip() for line in out.splitlines() if line.strip()]
            except Exception:
                tz_list = ["Asia/Shanghai", "Asia/Taipei", "Asia/Hong_Kong", "Asia/Tokyo", "UTC"]
        return tz_list if tz_list else ["Asia/Shanghai", "UTC"]

    @Slot(result="QVariantList")
    def get_locales(self):
        friendly = {
            "zh_TW.UTF-8": "繁體中文 (台灣) — zh_TW.UTF-8",
            "zh_HK.UTF-8": "繁體中文 (香港) — zh_HK.UTF-8",
            "zh_CN.UTF-8": "简体中文 (中国大陆) — zh_CN.UTF-8",
            "zh_SG.UTF-8": "简体中文 (新加坡) — zh_SG.UTF-8",
            "en_US.UTF-8": "English (United States) — en_US.UTF-8",
            "en_GB.UTF-8": "English (United Kingdom) — en_GB.UTF-8",
            "ja_JP.UTF-8": "日本語 (日本) — ja_JP.UTF-8",
            "ko_KR.UTF-8": "한국어 (대한민국) — ko_KR.UTF-8",
            "de_DE.UTF-8": "Deutsch (Deutschland) — de_DE.UTF-8",
            "fr_FR.UTF-8": "Français (France) — fr_FR.UTF-8",
            "es_ES.UTF-8": "Español (España) — es_ES.UTF-8",
            "ru_RU.UTF-8": "Русский (Россия) — ru_RU.UTF-8"
        }
        result = []
        seen = set()
        for code_str, label in friendly.items():
            result.append({"code": code_str, "label": label})
            seen.add(code_str)

        sup_file = Path("/usr/share/i18n/SUPPORTED")
        if sup_file.exists():
            for line in sup_file.read_text(encoding="utf-8", errors="ignore").splitlines():
                parts = line.strip().split()
                if len(parts) >= 2 and parts[1] == "UTF-8":
                    loc = parts[0]
                    if loc not in seen and not loc.startswith("C."):
                        seen.add(loc)
                        result.append({"code": loc, "label": loc})
        return result

    @Slot()
    def refresh_disks(self):
        try:
            out = subprocess.check_output(
                ["lsblk", "-b", "-J", "-d", "-o", "NAME,SIZE,MODEL,TYPE,TRAN"],
                text=True
            )
            data = json.loads(out)
            parsed = []
            for dev in data.get("blockdevices", []):
                name = dev.get("name", "")
                if dev.get("type") != "disk" or name.startswith(("loop", "zram", "sr", "nbd", "ram", "mtdblock")):
                    continue
                size_bytes = int(dev.get("size") or 0)
                size_str = _format_size(size_bytes)
                model = (dev.get("model") or "未知磁碟").strip()
                tran = (dev.get("tran") or "").upper()
                path = f"/dev/{name}"
                too_small = size_bytes < MIN_REQUIRED_BYTES or name.startswith("fd")
                label = f"{path} — {model} ({size_str})" + (f" [{tran}]" if tran else "")
                # 優先排列空間足夠的內接磁碟，其次足夠的 USB，空間不足或軟碟排最後
                if too_small:
                    priority = 2
                elif tran == "USB":
                    priority = 1
                else:
                    priority = 0
                parsed.append({
                    "path": path,
                    "label": label,
                    "size": size_str,
                    "sizeBytes": size_bytes,
                    "tooSmall": too_small,
                    "tran": tran,
                    "recommendedVtoyGiB": _recommend_vtoy_gib(size_bytes),
                    "model": model,
                    "_prio": priority,
                })
            parsed.sort(key=lambda d: d["_prio"])
            rec_idx = 0
            for idx, d in enumerate(parsed):
                if not d["tooSmall"]:
                    rec_idx = idx
                    break
            for d in parsed:
                d.pop("_prio", None)
            self._disks = parsed
            self._recommended_disk_index = rec_idx
            self._usb_disks = [d for d in parsed if d.get("tran") == "USB"]
        except Exception as e:
            self._disks = [{"path": "/dev/vda", "label": f"偵測失敗 ({e})", "size": "0 B", "sizeBytes": 0, "tooSmall": True, "tran": "", "recommendedVtoyGiB": 32, "model": "Error"}]
            self._recommended_disk_index = 0
            self._usb_disks = []
        self.disksChanged.emit()
        self.usbDisksChanged.emit()

    @Slot()
    def refresh_vtoy_targets(self):
        targets = []
        try:
            out = subprocess.check_output(
                ["findmnt", "-b", "-J", "-l", "-o", "TARGET,SOURCE,FSTYPE,AVAIL,SIZE"],
                text=True
            )
            data = json.loads(out)
            for fs in data.get("filesystems", []):
                tgt = fs.get("target") or ""
                src = fs.get("source") or ""
                fstype = (fs.get("fstype") or "").lower()
                avail = int(fs.get("avail") or 0)
                if not src.startswith("/dev/") or tgt in ("/", "/boot", "/efi") or tgt.startswith(("/run/archiso", "/sys", "/proc", "/dev")):
                    continue
                if fstype in ("squashfs", "iso9660", "overlay", "tmpfs", "devtmpfs"):
                    continue
                is_ventoy = Path(tgt, "ventoy").is_dir() or Path(tgt, "Images").is_dir()
                rec_gib = _recommend_vtoy_gib(avail)
                too_small = avail < MIN_REQUIRED_BYTES
                tag = " [Ventoy]" if is_ventoy else ""
                targets.append({
                    "mountPoint": tgt,
                    "source": src,
                    "fstype": fstype,
                    "availBytes": avail,
                    "availStr": _format_size(avail),
                    "tooSmall": too_small,
                    "isVentoy": is_ventoy,
                    "recommendedVtoyGiB": rec_gib,
                    "label": f"{tgt} ({src}) — 可用 {_format_size(avail)}{tag}",
                    "_prio": 0 if (is_ventoy and not too_small) else (1 if not too_small else 2),
                })
            targets.sort(key=lambda t: t["_prio"])
            for t in targets:
                t.pop("_prio", None)
        except Exception:
            pass
        self._vtoy_targets = targets
        self.vtoyTargetsChanged.emit()

    @Slot(str)
    def run_usb_benchmark(self, disk_path):
        self._active_bench_disk = disk_path

        def _worker():
            if not disk_path or not os.path.exists(disk_path):
                self.usbBenchmarkFinished.emit(False, 0.0, 0.0, "error", "找不到指定的隨身碟裝置")
                return

            fd = None
            buf = None
            tmp_file = None
            mounted_by_us = False
            mount_dir = None

            try:
                # 1. 優先尋找已格式化的分區進行「暫存檔 4K 讀寫測試」（不影響現有資料）
                test_mnt = None
                try:
                    ls_out = subprocess.check_output(
                        ["lsblk", "-ln", "-o", "PATH,MOUNTPOINT,FSTYPE", disk_path],
                        text=True
                    )
                    for ln in ls_out.splitlines():
                        cols = ln.split()
                        if len(cols) >= 1 and cols[0] != disk_path:
                            part_p = cols[0]
                            cur_mnt = cols[1] if len(cols) >= 2 and cols[1].startswith("/") else ""
                            if cur_mnt:
                                test_mnt = cur_mnt
                                break
                            # 嘗試臨時唯讀/讀寫掛載以建立 32 MiB 暫存檔
                            tmp_mnt = Path("/tmp/velos-bench-mnt")
                            tmp_mnt.mkdir(parents=True, exist_ok=True)
                            r = subprocess.run(["mount", part_p, str(tmp_mnt)], capture_output=True)
                            if r.returncode == 0:
                                test_mnt = str(tmp_mnt)
                                mounted_by_us = True
                                mount_dir = tmp_mnt
                                break
                except Exception:
                    test_mnt = None

                buf = mmap.mmap(-1, 4096)
                buf.write(os.urandom(4096))

                if test_mnt and shutil.disk_usage(test_mnt).free >= 64 * 1000 * 1000:
                    tmp_file = Path(test_mnt) / ".velos_speed_test.tmp"
                    file_bytes = 32 * 1000 * 1000
                    blocks = file_bytes // 4096
                    # 預先寫入 32 MB 暫存檔
                    with open(tmp_file, "wb") as tf:
                        chunk = b"\x5a" * (1000 * 1000)
                        for _ in range(32):
                            tf.write(chunk)
                        tf.flush()
                        os.fsync(tf.fileno())

                    rw_flags = os.O_RDWR | getattr(os, "O_DIRECT", 0)
                    try:
                        fd = os.open(str(tmp_file), rw_flags)
                    except OSError:
                        fd = os.open(str(tmp_file), os.O_RDWR)

                    # 4K 隨機讀取（2 秒）
                    t0 = time.monotonic()
                    reads = 0
                    while time.monotonic() - t0 < 2.0:
                        blk = random.randint(0, blocks - 1)
                        os.lseek(fd, blk * 4096, os.SEEK_SET)
                        os.readv(fd, [buf])
                        reads += 1
                    r_elapsed = max(0.1, time.monotonic() - t0)
                    read_mbs = (reads * 4096) / (1000 * 1000) / r_elapsed

                    # 4K 隨機寫入（2.5 秒）
                    t1 = time.monotonic()
                    writes = 0
                    while time.monotonic() - t1 < 2.5:
                        blk = random.randint(0, blocks - 1)
                        os.lseek(fd, blk * 4096, os.SEEK_SET)
                        os.write(fd, buf)
                        writes += 1
                    os.fsync(fd)
                    w_elapsed = max(0.1, time.monotonic() - t1)
                    write_mbs = (writes * 4096) / (1000 * 1000) / w_elapsed

                    if getattr(self, "_active_bench_disk", "") != disk_path:
                        return
                    if write_mbs >= 5.0 and read_mbs >= 12.0:
                        grade = "green"
                        msg = f"速度優秀（固態隨身碟等級）：讀取 {read_mbs:.1f} MB/s・寫入 {write_mbs:.1f} MB/s"
                    elif write_mbs >= 1.0 and read_mbs >= 3.0:
                        grade = "yellow"
                        msg = f"速度普通（一般隨身碟）：讀取 {read_mbs:.1f} MB/s・寫入 {write_mbs:.1f} MB/s，日常使用可能偶發微頓"
                    else:
                        grade = "red"
                        msg = f"速度過慢（不適合作為系統盤）：讀取 {read_mbs:.1f} MB/s・寫入 {write_mbs:.2f} MB/s"
                    self.usbBenchmarkFinished.emit(True, round(read_mbs, 2), round(write_mbs, 2), grade, msg)
                    return

                # 2. 若為空白未格式化隨身碟或空間不足，自動退回純唯讀裸裝置測速
                out = subprocess.check_output(["blockdev", "--getsize64", disk_path], text=True).strip()
                disk_bytes = int(out)
                max_blocks = max(1, min(disk_bytes, 2 * 1000 ** 3) // 4096)
                flags = os.O_RDONLY | getattr(os, "O_DIRECT", 0)
                fd = os.open(disk_path, flags)
                t0 = time.monotonic()
                reads = 0
                while time.monotonic() - t0 < 4.0:
                    blk = random.randint(0, max_blocks - 1)
                    os.lseek(fd, blk * 4096, os.SEEK_SET)
                    os.readv(fd, [buf])
                    reads += 1
                elapsed = max(0.1, time.monotonic() - t0)
                read_mbs = (reads * 4096) / (1000 * 1000) / elapsed

                if getattr(self, "_active_bench_disk", "") != disk_path:
                    return
                if read_mbs >= 12.0:
                    grade = "green"
                    msg = f"速度優秀（固態隨身碟等級，讀取約 {read_mbs:.1f} MB/s），可流暢使用"
                elif read_mbs >= 3.0:
                    grade = "yellow"
                    msg = f"速度普通（讀取約 {read_mbs:.1f} MB/s），日常使用可能偶發微頓"
                else:
                    grade = "red"
                    msg = f"速度過慢（讀取僅 {read_mbs:.2f} MB/s），無法支撐流暢系統運行"
                self.usbBenchmarkFinished.emit(True, round(read_mbs, 2), 0.0, grade, msg)
            except Exception as e:
                if getattr(self, "_active_bench_disk", "") == disk_path:
                    self.usbBenchmarkFinished.emit(False, 0.0, 0.0, "error", f"測速失敗：{e}")
            finally:
                if fd is not None:
                    try:
                        os.close(fd)
                    except OSError:
                        pass
                if buf is not None:
                    buf.close()
                if tmp_file is not None and tmp_file.exists():
                    try:
                        tmp_file.unlink()
                    except OSError:
                        pass
                if mounted_by_us and mount_dir is not None:
                    subprocess.run(["umount", str(mount_dir)], capture_output=True)
        threading.Thread(target=_worker, daemon=True).start()

    @Slot()
    def refresh_partitions(self):
        try:
            out = subprocess.check_output(
                ["lsblk", "-b", "-J", "-o", "NAME,PATH,SIZE,FSTYPE,PARTTYPENAME,LABEL,TYPE"],
                text=True
            )
            data = json.loads(out)
            parts = []

            def _walk(nodes):
                for node in nodes:
                    if node.get("type") == "part":
                        path = node.get("path") or f"/dev/{node.get('name', '')}"
                        size_bytes = int(node.get("size") or 0)
                        size_str = _format_size(size_bytes)
                        fstype = (node.get("fstype") or "").strip()
                        parttype = (node.get("parttypename") or "").strip()
                        fs_label = (node.get("label") or "").strip()
                        is_efi = fstype.lower() == "vfat" or "efi" in parttype.lower()
                        too_small = size_bytes < MIN_REQUIRED_BYTES
                        meta_parts = []
                        if fstype:
                            meta_parts.append(fstype)
                        else:
                            meta_parts.append("未格式化")
                        if fs_label:
                            meta_parts.append(fs_label)
                        if parttype:
                            meta_parts.append(parttype)
                        label = f"{path} — {size_str} [{', '.join(meta_parts)}]"
                        parts.append({
                            "path": path,
                            "label": label,
                            "size": size_str,
                            "sizeBytes": size_bytes,
                            "fstype": fstype,
                            "parttype": parttype,
                            "isEfiCandidate": is_efi,
                            "tooSmallForRoot": too_small,
                        })
                    if node.get("children"):
                        _walk(node["children"])

            _walk(data.get("blockdevices", []))
            self._partitions = parts
        except Exception:
            self._partitions = []
        self.partitionsChanged.emit()

    @staticmethod
    def _part_path(disk_path, part_num):
        if any(tag in disk_path for tag in ("nvme", "mmcblk", "loop")):
            return f"{disk_path}p{part_num}"
        return f"{disk_path}{part_num}"

    @staticmethod
    def _run_cli(cmd):
        res = subprocess.run(cmd, capture_output=True, text=True)
        err = (res.stderr or res.stdout or "").strip()
        return res.returncode == 0, res.stdout, err

    @Slot(str, result="QVariantMap")
    def get_disk_layout(self, disk_path):
        if not disk_path:
            return {"ok": False, "disk": "", "table": "unknown", "sizeBytes": 0, "size": "0 B", "items": [], "error": "未指定磁碟"}

        lsblk_info = {}
        disk_size = 0
        try:
            out = subprocess.check_output(
                ["lsblk", "-b", "-J", "-o", "NAME,PATH,SIZE,FSTYPE,LABEL,MOUNTPOINT,TYPE", disk_path],
                text=True
            )
            bdevs = json.loads(out).get("blockdevices", [])
            if bdevs:
                disk_size = int(bdevs[0].get("size") or 0)
                for ch in bdevs[0].get("children", []) or []:
                    lsblk_info[ch.get("path", "")] = ch
        except Exception:
            pass

        ok, out, err = self._run_cli(["parted", "-s", "-m", disk_path, "unit", "B", "print", "free"])
        if not ok:
            # 可能是尚未初始化分區表的空白磁碟
            return {
                "ok": True,
                "disk": disk_path,
                "table": "unknown",
                "sizeBytes": disk_size,
                "size": _format_size(disk_size),
                "items": [{
                    "isFree": True,
                    "number": 0,
                    "path": "",
                    "startBytes": 1048576,
                    "endBytes": max(1048576, disk_size - 1048576),
                    "sizeBytes": max(0, disk_size - 2097152),
                    "size": _format_size(max(0, disk_size - 2097152)),
                    "fstype": "free",
                    "name": "未配置空間",
                    "flags": "",
                    "mounted": False,
                    "label": f"未初始化磁碟（{_format_size(disk_size)}）",
                }] if disk_size > 2097152 else [],
                "error": "",
            }

        table = "unknown"
        items = []
        lines = [ln.strip() for ln in out.splitlines() if ln.strip() and ln.strip() != "BYT;"]
        for ln in lines:
            fields = ln.rstrip(";").split(":")
            if fields[0] == disk_path and len(fields) >= 6:
                disk_size = int(fields[1].rstrip("B") or disk_size or 0)
                table = fields[5] or "unknown"
                continue
            if len(fields) >= 5 and fields[0].isdigit():
                num = int(fields[0])
                start_b = int(fields[1].rstrip("B") or 0)
                end_b = int(fields[2].rstrip("B") or 0)
                size_b = int(fields[3].rstrip("B") or 0)
                fs = fields[4].strip()
                if fs == "free":
                    # 忽略小於 2 MB 的對齊縫隙
                    if size_b < 2 * 1000 * 1000:
                        continue
                    items.append({
                        "isFree": True,
                        "number": 0,
                        "path": "",
                        "startBytes": start_b,
                        "endBytes": end_b,
                        "sizeBytes": size_b,
                        "size": _format_size(size_b),
                        "fstype": "free",
                        "name": "",
                        "flags": "",
                        "mounted": False,
                        "label": f"未配置空間 — {_format_size(size_b)}",
                    })
                else:
                    ppath = self._part_path(disk_path, num)
                    info = lsblk_info.get(ppath, {})
                    real_fs = (info.get("fstype") or fs or "").strip()
                    pname = fields[5].strip() if len(fields) > 5 else ""
                    flags = fields[6].strip() if len(fields) > 6 else ""
                    mounted = bool(info.get("mountpoint"))
                    items.append({
                        "isFree": False,
                        "number": num,
                        "path": ppath,
                        "startBytes": start_b,
                        "endBytes": end_b,
                        "sizeBytes": size_b,
                        "size": _format_size(size_b),
                        "fstype": real_fs or "未格式化",
                        "name": pname,
                        "flags": flags,
                        "mounted": mounted,
                        "label": f"{ppath} — {_format_size(size_b)} [{real_fs or '未格式化'}]" + (f" ({flags})" if flags else ""),
                    })

        return {
            "ok": True,
            "disk": disk_path,
            "table": table,
            "sizeBytes": disk_size,
            "size": _format_size(disk_size),
            "items": items,
            "error": "",
        }

    @Slot(str, result="QVariantMap")
    def create_gpt_table(self, disk_path):
        if not disk_path:
            return {"ok": False, "error": "未指定磁碟"}
        self._run_cli(["umount", "-R", "/mnt"])
        ok, _, err = self._run_cli(["wipefs", "-af", disk_path])
        if not ok:
            return {"ok": False, "error": f"清除磁碟簽章失敗：{err}"}
        ok, _, err = self._run_cli(["parted", "-s", disk_path, "mklabel", "gpt"])
        if not ok:
            return {"ok": False, "error": f"建立 GPT 分區表失敗：{err}"}
        self._run_cli(["partprobe", disk_path])
        self._run_cli(["udevadm", "settle"])
        self.refresh_disks()
        self.refresh_partitions()
        return {"ok": True, "error": ""}

    @Slot(str, "qint64", "qint64", str, str, result="QVariantMap")
    def create_partition(self, disk_path, start_bytes, end_bytes, role, fstype):
        if not disk_path or end_bytes <= start_bytes:
            return {"ok": False, "error": "分區範圍無效"}

        # 對齊至 1 MiB 邊界
        mib = 1048576
        aligned_start = ((start_bytes + mib - 1) // mib) * mib
        if aligned_start < mib:
            aligned_start = mib
        if end_bytes <= aligned_start + mib:
            return {"ok": False, "error": "可用空間過小（至少需大於 2 MB）"}

        before_nums = {
            item["number"] for item in self.get_disk_layout(disk_path).get("items", [])
            if not item.get("isFree")
        }

        role_names = {
            "efi": "EFI",
            "root": "VELOS_ROOT",
            "home": "VELOS_HOME",
            "swap": "VELOS_SWAP",
            "data": "VELOS_DATA",
        }
        part_name = role_names.get(role, "VELOS_PART")
        parted_fs = fstype if fstype in ("fat32", "ext4", "btrfs", "linux-swap") else "ext4"

        ok, _, err = self._run_cli([
            "parted", "-s", disk_path, "mkpart", part_name, parted_fs,
            f"{aligned_start}B", f"{end_bytes}B"
        ])
        if not ok:
            return {"ok": False, "error": f"建立分區失敗：{err}"}

        self._run_cli(["partprobe", disk_path])
        self._run_cli(["udevadm", "settle"])

        after_items = self.get_disk_layout(disk_path).get("items", [])
        new_nums = [
            item["number"] for item in after_items
            if not item.get("isFree") and item["number"] not in before_nums
        ]
        if not new_nums:
            return {"ok": False, "error": "分區已建立但無法識別新分區編號"}

        new_num = new_nums[0]
        if role == "efi":
            self._run_cli(["parted", "-s", disk_path, "set", str(new_num), "esp", "on"])
            self._run_cli(["partprobe", disk_path])
            self._run_cli(["udevadm", "settle"])

        new_path = self._part_path(disk_path, new_num)
        fmt_res = self.format_partition(new_path, parted_fs)
        if not fmt_res.get("ok"):
            return fmt_res
        return {"ok": True, "path": new_path, "error": ""}

    @Slot(str, int, result="QVariantMap")
    def delete_partition(self, disk_path, part_num):
        if not disk_path or part_num <= 0:
            return {"ok": False, "error": "無效的分區參數"}
        ppath = self._part_path(disk_path, part_num)
        self._run_cli(["umount", ppath])
        ok, _, err = self._run_cli(["parted", "-s", disk_path, "rm", str(part_num)])
        if not ok:
            return {"ok": False, "error": f"刪除分區失敗：{err}"}
        self._run_cli(["partprobe", disk_path])
        self._run_cli(["udevadm", "settle"])
        self.refresh_partitions()
        return {"ok": True, "error": ""}

    @Slot(str, str, result="QVariantMap")
    def format_partition(self, part_path, fstype):
        if not part_path:
            return {"ok": False, "error": "未指定分區"}
        self._run_cli(["umount", part_path])
        if fstype == "fat32":
            cmd = ["mkfs.fat", "-F32", "-n", "EFI", part_path]
        elif fstype == "btrfs":
            cmd = ["mkfs.btrfs", "-f", "-L", "VelOS", part_path]
        elif fstype == "linux-swap":
            cmd = ["mkswap", "-L", "VelOS_Swap", part_path]
        else:
            cmd = ["mkfs.ext4", "-F", "-L", "VelOS", part_path]
        ok, _, err = self._run_cli(cmd)
        if not ok:
            return {"ok": False, "error": f"格式化失敗：{err}"}
        self._run_cli(["udevadm", "settle"])
        self.refresh_partitions()
        return {"ok": True, "error": ""}

    def _fmt_speed(self, bps):
        if bps >= 1_000_000:
            return f"{bps / 1_000_000:.1f} MB/s"
        return f"{max(1, int(bps / 1000))} KB/s"

    def _probe_download(self, url, timeout=4):
        try:
            cmd = [
                "curl", "-fsSL", "--connect-timeout", "3", "--max-time", str(timeout),
                "--speed-time", "2", "--speed-limit", "512",
                "-o", "/dev/null",
                "-w", "%{size_download} %{time_total} %{time_starttransfer}", url,
            ]
            res = subprocess.run(cmd, capture_output=True, text=True)
            # exit 0 (下完) 或 exit 28 (達 max-time 截斷但已有大量資料傳輸) 皆可計算真實吞吐量
            if res.returncode in (0, 28) and res.stdout.strip():
                parts = res.stdout.strip().split()
                if len(parts) >= 3:
                    size_b = float(parts[0])
                    t_total = float(parts[1])
                    t_start = float(parts[2])
                    xfer_t = max(0.02, t_total - t_start)
                    if size_b > 4096:
                        return size_b / xfer_t
        except Exception:
            pass
        return None

    def _probe_stable_speed(self, url, timeout=4):
        # 連續兩次短時下載測速以兼顧速度與穩定性（取較低值懲罰波動過大節點）
        s1 = self._probe_download(url, timeout=timeout)
        if s1 is None:
            return None
        s2 = self._probe_download(url, timeout=timeout)
        if s2 is None:
            return None
        return min(s1, s2) * 0.6 + ((s1 + s2) / 2.0) * 0.4

    def _run_mirror_tests(self):
        # 步驟 2：Arch Linux 鏡像站下載速度與穩定性測試
        self._arch_mirror_state = "testing"
        self._arch_mirror_desc = ""
        self._aur_mirror_state = "idle"
        self._aur_mirror_desc = ""
        self._github_mirror_state = "idle"
        self._github_mirror_desc = ""
        self.mirrorStatusChanged.emit()

        arch_candidates = [
            ("TUNA 清華", "https://mirrors.tuna.tsinghua.edu.cn/archlinux"),
            ("USTC 中科大", "https://mirrors.ustc.edu.cn/archlinux"),
            ("Aliyun 阿里雲", "https://mirrors.aliyun.com/archlinux"),
            ("BFSU 北外", "https://mirrors.bfsu.edu.cn/archlinux"),
            ("NJU 南大", "https://mirror.nju.edu.cn/archlinux"),
            ("Arch Geo", "https://geo.mirror.pkgbuild.com"),
            ("Rackspace", "https://mirror.rackspace.com/archlinux"),
        ]
        arch_quick = []
        with ThreadPoolExecutor(max_workers=5) as pool:
            futs = {
                pool.submit(self._probe_download, f"{base_url}/extra/os/x86_64/extra.db", 3): (name, base_url)
                for name, base_url in arch_candidates
            }
            for fut in as_completed(futs):
                name, base_url = futs[fut]
                bps = fut.result()
                if bps is not None:
                    arch_quick.append((bps, name, base_url))

        arch_results = []
        if arch_quick:
            arch_quick.sort(key=lambda x: x[0], reverse=True)
            # 並行對前三快候選進行穩定性複測
            with ThreadPoolExecutor(max_workers=3) as pool:
                re_futs = {
                    pool.submit(self._probe_download, f"{base_url}/extra/os/x86_64/extra.db", 3): (bps1, name, base_url)
                    for bps1, name, base_url in arch_quick[:3]
                }
                for fut in as_completed(re_futs):
                    bps1, name, base_url = re_futs[fut]
                    bps2 = fut.result()
                    score = (min(bps1, bps2) * 0.6 + ((bps1 + bps2) / 2.0) * 0.4) if bps2 else (bps1 * 0.5)
                    arch_results.append((score, name, base_url))
            for bps1, name, base_url in arch_quick[3:]:
                arch_results.append((bps1 * 0.8, name, base_url))

        if arch_results:
            arch_results.sort(key=lambda x: x[0], reverse=True)
            best_bps, best_name, best_url = arch_results[0]
            self._best_arch_mirror = best_url
            self._arch_mirror_state = "ok"
            self._arch_mirror_desc = f"{best_name} ({self._fmt_speed(best_bps)})"
            if os.geteuid() == 0 and os.environ.get("VELOS_TEST_MODE") != "1":
                try:
                    lines = ["## VelOS Installer Auto-Ranked Mirrorlist"]
                    for b, n, u in arch_results:
                        lines.append(f"# {n} ({self._fmt_speed(b)})")
                        lines.append(f"Server = {u}/$repo/os/$arch")
                    Path("/etc/pacman.d/mirrorlist").write_text("\n".join(lines) + "\n", encoding="utf-8")
                except Exception:
                    pass
        else:
            self._arch_mirror_state = "error"
            self._arch_mirror_desc = ""
        self.mirrorStatusChanged.emit()

        # 步驟 3：AUR 倉庫下載速度與穩定性測試
        self._aur_mirror_state = "testing"
        self.mirrorStatusChanged.emit()
        aur_bps = self._probe_stable_speed("https://aur.archlinux.org/packages-meta-ext-v1.json.gz", timeout=4)
        if aur_bps is None:
            aur_bps = self._probe_download("https://aur.archlinux.org/packages.gz", timeout=4)
        if aur_bps is None:
            aur_bps = self._probe_download("https://aur.archlinux.org/rpc/v5/info?arg[]=yay-bin", timeout=3)
        if aur_bps is not None:
            self._best_aur_url = "https://aur.archlinux.org"
            self._aur_mirror_state = "ok"
            self._aur_mirror_desc = f"AUR ({self._fmt_speed(aur_bps)})"
        else:
            self._aur_mirror_state = "error"
            self._aur_mirror_desc = ""
        self.mirrorStatusChanged.emit()

        # 步驟 4：GitHub 直連與加速節點下載速度與穩定性測試
        self._github_mirror_state = "testing"
        self.mirrorStatusChanged.emit()
        test_file = "https://github.com/velade/VelOS/archive/refs/heads/Stable.tar.gz"
        test_fallback = "https://raw.githubusercontent.com/velade/VelOS/Stable/optional-components/manifest.json"
        gh_candidates = [
            ("Direct", ""),
            ("ghfast.top", "https://ghfast.top/"),
            ("gh-proxy.com", "https://gh-proxy.com/"),
            ("ghproxy.net", "https://ghproxy.net/"),
            ("mirror.ghproxy", "https://mirror.ghproxy.com/"),
        ]
        def _probe_gh(item):
            name, prefix = item
            p_url = f"{prefix}{test_file}" if prefix else test_file
            bps = self._probe_stable_speed(p_url, timeout=6)
            if bps is None:
                fb_url = f"{prefix}{test_fallback}" if prefix else test_fallback
                bps = self._probe_download(fb_url, timeout=6)
            if bps is not None:
                # 若直連與代理速度接近，略微偏好直連避免第三方轉發波動
                score = bps * 1.15 if prefix == "" else bps
                return (score, bps, name, prefix)
            return None

        gh_results = []
        with ThreadPoolExecutor(max_workers=5) as pool:
            for res in pool.map(_probe_gh, gh_candidates):
                if res is not None:
                    gh_results.append(res)

        if gh_results:
            # 若 Direct 直連已達 500 KB/s 以上，優先使用官方直連以確保 git/API 相容性
            direct_hit = next((r for r in gh_results if r[2] == "Direct" and r[1] >= 500 * 1000), None)
            if direct_hit:
                _, best_bps, best_name, best_prefix = direct_hit
            else:
                gh_results.sort(key=lambda x: x[0], reverse=True)
                _, best_bps, best_name, best_prefix = gh_results[0]
            self._best_github_mirror = best_prefix
            self._github_mirror_state = "ok"
            self._github_mirror_desc = f"{best_name} ({self._fmt_speed(best_bps)})"
        else:
            self._best_github_mirror = ""
            self._github_mirror_state = "error"
            self._github_mirror_desc = ""
        self.mirrorStatusChanged.emit()
        self.fetch_optional_components()

    @Slot()
    def fetch_optional_components(self):
        def _worker():
            self._optional_loading = True
            self._optional_error = ""
            self.optionalComponentsChanged.emit()

            data = None
            local_manifest = Path(__file__).resolve().parent.parent / "optional-components" / "manifest.json"
            if local_manifest.is_file():
                try:
                    data = json.loads(local_manifest.read_text(encoding="utf-8"))
                except Exception:
                    data = None

            if data is None:
                branch_file = Path(__file__).resolve().parent.parent / "REMOTE_BRANCH"
                branch = branch_file.read_text(encoding="utf-8").strip() if branch_file.is_file() else ("main" if self.buildVersion == "test" else "Stable")
                raw_url = f"https://raw.githubusercontent.com/velade/VelOS/{branch}/optional-components/manifest.json"
                urls = []
                if self._best_github_mirror:
                    p = self._best_github_mirror.rstrip("/") + "/"
                    urls.append(f"{p}{raw_url}")
                urls.append(raw_url)
                for u in urls:
                    try:
                        out = subprocess.check_output(
                            ["curl", "-fsSL", "--connect-timeout", "8", "--max-time", "15", u],
                            text=True
                        )
                        data = json.loads(out)
                        break
                    except Exception:
                        data = None

            if isinstance(data, dict) and isinstance(data.get("components"), list):
                self._optional_categories = data.get("categories", []) if isinstance(data.get("categories"), list) else []
                self._optional_components = data["components"]
                self._optional_error = ""
            else:
                self._optional_error = "無法從 GitHub 取得可選組件清單"
            self._optional_loading = False
            self.optionalComponentsChanged.emit()

        threading.Thread(target=_worker, daemon=True).start()

    @Slot()
    def check_network(self):
        def _worker():
            self._network_state = "testing"
            self._arch_mirror_state = "idle"
            self._aur_mirror_state = "idle"
            self._github_mirror_state = "idle"
            self.mirrorStatusChanged.emit()

            ok = False
            for url in ["http://archlinux.org", "https://tsinghua.edu.cn"]:
                try:
                    res = subprocess.run(
                        ["curl", "-Is", "--connect-timeout", "3", url],
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL
                    )
                    if res.returncode == 0:
                        ok = True
                        break
                except Exception:
                    pass
            if self._network_ok != ok:
                self._network_ok = ok
                self.networkStatusChanged.emit()
            self._network_state = "ok" if ok else "error"
            self.mirrorStatusChanged.emit()
            if ok:
                if not self._tz_detected:
                    for tz_url in ["http://ip-api.com" + "/line/?fields=timezone", "https://ipapi.co" + "/timezone/"]:
                        try:
                            tz_out = subprocess.check_output(
                                ["curl", "-fsS", "--connect-timeout", "3", tz_url],
                                text=True
                            ).strip()
                            if "/" in tz_out and len(tz_out) < 40:
                                self._tz_detected = True
                                self.timezoneDetected.emit(tz_out)
                                break
                        except Exception:
                            pass
                self._run_mirror_tests()
        threading.Thread(target=_worker, daemon=True).start()

    @Slot(str, result=str)
    def sanitize_username(self, raw_name):
        s = unicodedata.normalize("NFKD", (raw_name or "").strip())
        s = s.encode("ascii", "ignore").decode("ascii").lower()
        m = re.search(r"[a-z][a-z0-9]*", s)
        u = m.group(0) if m else "velos"
        if u == "root":
            u = "velos"
        return u[:32]

    @Slot(result="QVariantList")
    def get_slides(self):
        slides_dir = Path(__file__).resolve().parent / "slides"
        result = []
        if slides_dir.exists():
            for html_file in sorted(slides_dir.glob("*.html")):
                result.append({
                    "title": html_file.stem,
                    "fileUrl": html_file.as_uri(),
                })
        return result

    @Slot(result=str)
    def get_last_logs(self):
        log_p = Path("/tmp/velos-install.log")
        if log_p.exists():
            lines = log_p.read_text(encoding="utf-8", errors="replace").splitlines()
            return "\n".join(lines[-35:])
        return "無可用日誌記錄"

    @Slot(str, result="QVariantMap")
    def export_install_log(self, dest_dir=""):
        try:
            target_dir = Path(dest_dir.strip()) if dest_dir.strip() else Path.home()
            target_dir.mkdir(parents=True, exist_ok=True)
            out_path = target_dir / f"velos-install-{time.strftime('%Y%m%d-%H%M%S')}.log"
            src_log = Path("/tmp/velos-install.log")
            if src_log.exists():
                shutil.copy2(src_log, out_path)
            else:
                out_path.write_text("\n".join(self._log_buffer), encoding="utf-8")
            return {"ok": True, "path": str(out_path)}
        except Exception as e:
            return {"ok": False, "error": str(e)}

    @Property(int, notify=progressChanged)
    def currentPercent(self):
        return self._latest_percent

    @Property(str, notify=progressChanged)
    def currentStatus(self):
        return self._latest_status

    @Slot(result=str)
    def get_buffered_logs(self):
        return "\n".join(self._log_buffer)

    def _start_runner(self, phase, config_json_str):
        config_path = Path("/tmp/velos-install.json")
        config_path.write_text(config_json_str, encoding="utf-8")

        runner_script = Path(__file__).resolve().parent / "backend" / "install-runner.sh"
        self._current_phase = phase
        self._process = QProcess(self)
        if os.environ.get("VELOS_TEST_MODE") == "1":
            env = QProcessEnvironment.systemEnvironment()
            env.insert("VELOS_TEST_MODE", "1")
            self._process.setProcessEnvironment(env)
        self._process.setProcessChannelMode(QProcess.MergedChannels)
        self._process.readyReadStandardOutput.connect(self._handle_stdout)
        self._process.finished.connect(self._handle_finished)
        self._process.start("bash", [str(runner_script), str(config_path), phase])

    @Slot(str)
    def start_base_installation(self, config_json_str):
        if self._base_started:
            return
        self._base_started = True
        self._base_done = False
        self._base_ok = True
        self._base_err = ""
        self._pending_config_json = None
        self._latest_percent = 0
        self._latest_status = ""
        self._log_buffer = []
        self._start_runner("base", config_json_str)

    @Slot(str)
    def start_installation(self, config_json_str):
        if not self._base_started:
            self._start_runner("all", config_json_str)
            return
        if self._base_done:
            if not self._base_ok:
                self.installFinished.emit(False, self._base_err)
            else:
                self._start_runner("config", config_json_str)
            return
        # Phase 1 仍在背景執行中，暫存完整設定待其完成後自動接續 Phase 2
        self._pending_config_json = config_json_str

    def _handle_stdout(self):
        if not self._process:
            return
        raw = bytes(self._process.readAllStandardOutput()).decode("utf-8", errors="replace")
        for line in raw.splitlines():
            if line.startswith("PROGRESS:"):
                parts = line.split(":", 2)
                if len(parts) == 3 and parts[1].isdigit():
                    self._latest_percent = int(parts[1])
                    self._latest_status = parts[2]
                    self.progressChanged.emit(self._latest_percent, self._latest_status)
            else:
                self._log_buffer.append(line)
                if len(self._log_buffer) > 1000:
                    self._log_buffer = self._log_buffer[-1000:]
                self.logReceived.emit(line)

    def _handle_finished(self, exit_code, _exit_status):
        if self._current_phase == "base":
            self._base_done = True
            if exit_code == 0:
                self._base_ok = True
                if self._pending_config_json is not None:
                    pending = self._pending_config_json
                    self._pending_config_json = None
                    self._start_runner("config", pending)
            else:
                self._base_ok = False
                self._base_err = f"基礎系統安裝階段發生錯誤（退出碼：{exit_code}），請檢查上方日誌。"
                if self._pending_config_json is not None:
                    self._pending_config_json = None
                    self.installFinished.emit(False, self._base_err)
            return

        if exit_code == 0:
            self.installFinished.emit(True, "VelOS 已成功安裝至您的電腦！")
        else:
            self.installFinished.emit(False, f"安裝過程中發生錯誤（退出碼：{exit_code}），請檢查上方日誌。")

    @Slot()
    def reboot_system(self):
        if os.environ.get("VELOS_TEST_MODE") == "1":
            QGuiApplication.quit()
            return
        subprocess.Popen(["systemctl", "reboot"])

    @Slot()
    def poweroff_system(self):
        if os.environ.get("VELOS_TEST_MODE") == "1":
            QGuiApplication.quit()
            return
        subprocess.Popen(["systemctl", "poweroff"])

    @Slot()
    def open_terminal(self):
        for cmd in ("foot", "weston-terminal", "alacritty", "kitty", "xterm"):
            if shutil.which(cmd):
                try:
                    subprocess.Popen([cmd], start_new_session=True)
                    return
                except Exception:
                    continue

    @Property(bool, notify=wifiNetworksChanged)
    def hasWifi(self):
        try:
            for p in Path("/sys/class/net").iterdir():
                if (p / "wireless").is_dir() or (p / "phy80211").is_dir():
                    return True
        except Exception:
            pass
        try:
            res = subprocess.run(
                ["nmcli", "-t", "-f", "TYPE,DEVICE", "dev"],
                capture_output=True, text=True, timeout=3
            )
            return any(line.startswith("wifi:") for line in res.stdout.splitlines())
        except Exception:
            return False

    @Property("QVariantList", notify=wifiNetworksChanged)
    def wifiNetworks(self):
        return self._wifi_networks

    @Property(bool, notify=wifiNetworksChanged)
    def wifiScanning(self):
        return self._wifi_scanning

    @Property(bool, notify=wifiNetworksChanged)
    def wifiConnecting(self):
        return self._wifi_connecting

    @Slot()
    def scan_wifi(self):
        if self._wifi_scanning:
            return
        self._wifi_scanning = True
        self.wifiNetworksChanged.emit()

        def _worker():
            nets = {}
            try:
                res = subprocess.run(
                    ["nmcli", "-t", "-f", "ACTIVE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list", "--rescan", "yes"],
                    capture_output=True, text=True, timeout=15
                )
                for raw in res.stdout.splitlines():
                    # Unescape nmcli terse colons (\:) safely
                    parts = []
                    buf = []
                    esc = False
                    for ch in raw:
                        if esc:
                            buf.append(ch)
                            esc = False
                        elif ch == "\\":
                            esc = True
                        elif ch == ":":
                            parts.append("".join(buf))
                            buf = []
                        else:
                            buf.append(ch)
                    parts.append("".join(buf))
                    if len(parts) < 4:
                        continue
                    active = parts[0].strip().lower() in ("yes", "是", "true", "1")
                    ssid = parts[1].strip()
                    if not ssid:
                        continue
                    try:
                        sig = int(parts[2].strip())
                    except Exception:
                        sig = 0
                    sec = parts[3].strip()
                    prev = nets.get(ssid)
                    if prev is None or (active and not prev["active"]) or (active == prev["active"] and sig > prev["signal"]):
                        nets[ssid] = {"ssid": ssid, "signal": sig, "security": sec, "active": active}
            except Exception:
                pass
            self._wifi_networks = sorted(
                nets.values(),
                key=lambda x: (0 if x["active"] else 1, -x["signal"], x["ssid"].lower())
            )
            self._wifi_scanning = False
            self.wifiNetworksChanged.emit()

        threading.Thread(target=_worker, daemon=True).start()

    @Slot(str, str)
    def connect_wifi(self, ssid, password):
        ssid = (ssid or "").strip()
        if not ssid or self._wifi_connecting:
            return
        self._wifi_connecting = True
        self.wifiNetworksChanged.emit()

        def _worker():
            ok = False
            msg = ""
            try:
                cmd = ["nmcli", "dev", "wifi", "connect", ssid]
                if password:
                    cmd += ["password", password]
                res = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
                if res.returncode == 0:
                    ok = True
                    msg = ssid
                else:
                    msg = (res.stderr or res.stdout or "連線失敗").strip()
            except Exception as e:
                msg = str(e)
            self._wifi_connecting = False
            self.wifiNetworksChanged.emit()
            self.wifiConnectFinished.emit(ok, msg)
            if ok:
                self.check_network()

        threading.Thread(target=_worker, daemon=True).start()

    @Property(bool, notify=bluetoothDevicesChanged)
    def hasBluetooth(self):
        try:
            bt_dir = Path("/sys/class/bluetooth")
            if bt_dir.is_dir() and any(p.name.startswith("hci") for p in bt_dir.iterdir()):
                return True
        except Exception:
            pass
        return False

    @Property("QVariantList", notify=bluetoothDevicesChanged)
    def bluetoothDevices(self):
        return self._bt_devices

    @Property(bool, notify=bluetoothDevicesChanged)
    def bluetoothScanning(self):
        return self._bt_scanning

    @Property(bool, notify=bluetoothDevicesChanged)
    def bluetoothBusy(self):
        return self._bt_busy

    @Slot()
    def scan_bluetooth(self):
        if self._bt_scanning:
            return
        self._bt_scanning = True
        self.bluetoothDevicesChanged.emit()

        def _worker():
            devices = {}
            try:
                subprocess.run(["bluetoothctl", "power", "on"], capture_output=True, text=True, timeout=5)
                subprocess.run(["bluetoothctl", "--timeout", "6", "scan", "on"], capture_output=True, text=True, timeout=10)
                res_all = subprocess.run(["bluetoothctl", "devices"], capture_output=True, text=True, timeout=5)
                res_conn = subprocess.run(["bluetoothctl", "devices", "Connected"], capture_output=True, text=True, timeout=5)
                res_pair = subprocess.run(["bluetoothctl", "devices", "Paired"], capture_output=True, text=True, timeout=5)
                conn_macs = {ln.split()[1] for ln in res_conn.stdout.splitlines() if ln.startswith("Device ") and len(ln.split()) >= 2}
                pair_macs = {ln.split()[1] for ln in res_pair.stdout.splitlines() if ln.startswith("Device ") and len(ln.split()) >= 2}
                for ln in res_all.stdout.splitlines():
                    if not ln.startswith("Device "):
                        continue
                    parts = ln.split(None, 2)
                    if len(parts) < 3:
                        continue
                    mac, name = parts[1].strip(), parts[2].strip()
                    devices[mac] = {
                        "mac": mac,
                        "name": name,
                        "connected": mac in conn_macs,
                        "paired": mac in pair_macs,
                    }
            except Exception:
                pass
            self._bt_devices = sorted(
                devices.values(),
                key=lambda x: (0 if x["connected"] else (1 if x["paired"] else 2), x["name"].lower())
            )
            self._bt_scanning = False
            self.bluetoothDevicesChanged.emit()

        threading.Thread(target=_worker, daemon=True).start()

    @Slot(str)
    def connect_bluetooth(self, mac):
        mac = (mac or "").strip()
        if not mac or self._bt_busy:
            return
        self._bt_busy = True
        self.bluetoothDevicesChanged.emit()

        def _worker():
            ok = False
            msg = ""
            try:
                subprocess.run(["bluetoothctl", "power", "on"], capture_output=True, text=True, timeout=5)
                subprocess.run(["bluetoothctl", "pair", mac], capture_output=True, text=True, timeout=15)
                subprocess.run(["bluetoothctl", "trust", mac], capture_output=True, text=True, timeout=5)
                res = subprocess.run(["bluetoothctl", "connect", mac], capture_output=True, text=True, timeout=15)
                if res.returncode == 0 or "Connection successful" in (res.stdout or ""):
                    ok = True
                    msg = mac
                else:
                    msg = (res.stderr or res.stdout or "配對或連線失敗").strip()
            except Exception as e:
                msg = str(e)
            self._bt_busy = False
            self.bluetoothDevicesChanged.emit()
            self.bluetoothActionFinished.emit(ok, msg)
            if ok:
                self.scan_bluetooth()

        threading.Thread(target=_worker, daemon=True).start()

def main():
    if "--test" in sys.argv:
        os.environ["VELOS_TEST_MODE"] = "1"
        sys.argv = [a for a in sys.argv if a != "--test"]
    os.environ.setdefault("XCURSOR_THEME", "Bibata-Material-Deep-Blue")
    os.environ.setdefault("XCURSOR_SIZE", "24")
    signal.signal(signal.SIGINT, signal.SIG_DFL)

    if hasattr(os, "geteuid") and os.geteuid() == 0:
        flags = os.environ.get("QTWEBENGINE_CHROMIUM_FLAGS", "")
        if "--no-sandbox" not in flags:
            os.environ["QTWEBENGINE_CHROMIUM_FLAGS"] = (flags + " --no-sandbox").strip()

    QtWebEngineQuick.initialize()
    app = QGuiApplication(sys.argv)
    # 優先載入隨 ISO / 專案內建的 PingFang 字體（並相容宿主機 Apple PingFang.ttc）
    for _fp in (
        Path("/usr/share/fonts/PingFang/PingFangTC-Regular.otf"),
        Path(__file__).resolve().parent.parent / "configs" / "ventoy" / "PingFangTC-Regular.otf",
        Path("/usr/share/fonts/Apple/PingFang.ttc"),
    ):
        if _fp.is_file():
            _fid = QFontDatabase.addApplicationFont(str(_fp))
            if _fid >= 0:
                _fams = QFontDatabase.applicationFontFamilies(_fid)
                if _fams:
                    _fam = "PingFang TC" if "PingFang TC" in _fams else _fams[0]
                    app.setFont(QFont(_fam))
                    break
    engine = QQmlApplicationEngine()

    backend = InstallerBackend()
    backend.setParent(app)
    engine.rootContext().setContextProperty("backend", backend)

    qml_file = Path(__file__).resolve().parent / "qml" / "main.qml"
    engine.load(str(qml_file))

    if not engine.rootObjects():
        sys.exit(-1)

    timer = QTimer()
    timer.timeout.connect(lambda: None)
    timer.start(200)

    rc = app.exec()
    del engine
    sys.exit(rc)

if __name__ == "__main__":
    main()

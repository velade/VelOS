#!/usr/bin/env python3
"""VelOS Desktop Tool — Material 3 QML launcher (Windows & Linux x86_64).
- Default mode: Create VelOS Installer USB (Ventoy + VelOS.iso, no QEMU required).
- Portable modes: Dynamically detect or temporarily install QEMU, and clean up only if installed by us.
"""
import json
import os
import platform
import re
import shutil
import signal
import struct
import subprocess
import sys
import threading
import urllib.request
import uuid
from pathlib import Path

from PySide6.QtCore import QObject, Property, Signal, Slot
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

APP_DIR = Path(__file__).resolve().parent


def _find_system_qemu() -> str:
    sys_name = platform.system()
    if sys_name == "Windows":
        for c in (
            Path(r"C:\Program Files\qemu\qemu-system-x86_64.exe"),
            Path(r"C:\Program Files (x86)\qemu\qemu-system-x86_64.exe"),
        ):
            if c.is_file():
                return str(c)
    return shutil.which("qemu-system-x86_64") or ""


def _find_uefi_fw(qemu_bin: str) -> str:
    qdir = Path(qemu_bin).resolve().parent if qemu_bin else Path("")
    candidates = [
        "/usr/share/edk2/x64/OVMF_CODE.4m.fd",
        "/usr/share/OVMF/OVMF_CODE.fd",
        "/usr/share/qemu/OVMF.fd",
        str(qdir / "share" / "edk2-x86_64-code.fd"),
        str(qdir.parent / "share" / "edk2-x86_64-code.fd"),
        r"C:\Program Files\qemu\share\edk2-x86_64-code.fd",
    ]
    for c in candidates:
        if c and Path(c).is_file():
            return c
    return ""


def _append_vhd_footer(raw_path: Path, size_gib: int):
    size_bytes = int(size_gib) * 1024 * 1024 * 1024
    total_sectors = size_bytes // 512
    spt, heads = 63, 16
    cyls = min(65535, total_sectors // (spt * heads))
    footer = bytearray(512)
    footer[0:8] = b"conectix"
    struct.pack_into(">I", footer, 8, 0x00000002)
    struct.pack_into(">I", footer, 12, 0x00010000)
    struct.pack_into(">Q", footer, 16, 0xFFFFFFFFFFFFFFFF)
    footer[28:32] = b"vel "
    struct.pack_into(">I", footer, 32, 0x00010000)
    footer[36:40] = b"Wi2k"
    struct.pack_into(">Q", footer, 40, size_bytes)
    struct.pack_into(">Q", footer, 48, size_bytes)
    footer[56:60] = struct.pack(">HBB", cyls, heads, spt)
    struct.pack_into(">I", footer, 60, 2)
    footer[68:84] = uuid.uuid4().bytes
    struct.pack_into(">I", footer, 64, (~sum(footer)) & 0xFFFFFFFF)

    with open(raw_path, "r+b") as f:
        f.seek(size_bytes)
        f.write(footer)


class LauncherBackend(QObject):
    usbDisksChanged = Signal()
    taskStatus = Signal(bool, str)       # (busy, message)
    taskFinished = Signal(bool, str)     # (ok, message)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._usb_disks = []
        self.refresh_usb_disks()

    @Property(str, constant=True)
    def osName(self):
        return platform.system()

    @Property(str, constant=True)
    def defaultIso(self):
        for search_dir in (APP_DIR, APP_DIR.parent, Path.cwd()):
            isos = sorted(search_dir.glob("velos*.iso"), reverse=True)
            if isos:
                return str(isos[0])
        return ""

    @Property(str, constant=True)
    def defaultVhdDir(self):
        return str(Path.home() / "VelOS-Portable")

    @Property(bool, constant=True)
    def hasHwAccel(self):
        if platform.system() == "Linux":
            return Path("/dev/kvm").exists()
        return True

    @Property("QVariantList", notify=usbDisksChanged)
    def usbDisks(self):
        return self._usb_disks

    @Slot(result=bool)
    def has_system_qemu(self):
        return bool(_find_system_qemu())

    @Slot(str, result=int)
    def get_folder_avail_gib(self, folder_path):
        try:
            p = Path(folder_path.strip() or str(Path.home()))
            while not p.exists() and p != p.parent:
                p = p.parent
            free_b = shutil.disk_usage(p).free
            return max(0, int((free_b - 512 * 1024 * 1024) // (1024 ** 3)))
        except Exception:
            return 0

    @Slot(str, result=int)
    def get_recommended_vhd_gib(self, folder_path):
        avail = self.get_folder_avail_gib(folder_path)
        for tier in (256, 128, 64, 32):
            if avail >= tier:
                return tier
        return 32

    @Slot()
    def refresh_usb_disks(self):
        sys_name = platform.system()
        items = []
        if sys_name == "Linux":
            try:
                out = subprocess.check_output(
                    ["lsblk", "-b", "-J", "-o", "NAME,SIZE,MODEL,TYPE,TRAN,MOUNTPOINT"],
                    text=True
                )
                for d in json.loads(out).get("blockdevices", []):
                    if d.get("type") != "disk" or (d.get("tran") or "").lower() != "usb":
                        continue
                    name = d.get("name", "")
                    gib = int(d.get("size") or 0) / (1024 ** 3)
                    model = (d.get("model") or "USB Drive").strip()
                    path = f"/dev/{name}"
                    mounts = [ch["mountpoint"] for ch in (d.get("children", []) or []) if ch.get("mountpoint")]
                    items.append({
                        "path": path,
                        "label": f"{path} — {model} ({gib:.1f} GiB) [USB]",
                        "mounted": len(mounts) > 0,
                        "mountInfo": ", ".join(mounts),
                    })
            except Exception:
                pass
        elif sys_name == "Windows":
            try:
                out = subprocess.check_output(
                    ["powershell", "-NoProfile", "-Command",
                     "Get-Disk | Where-Object { $_.BusType -eq 'USB' } | Select-Object Number,FriendlyName,Size | ConvertTo-Json"],
                    text=True
                )
                raw = json.loads(out) if out.strip() else []
                if isinstance(raw, dict):
                    raw = [raw]
                for d in raw:
                    num = d.get("Number")
                    gib = int(d.get("Size") or 0) / (1024 ** 3)
                    model = d.get("FriendlyName") or "USB Drive"
                    path = rf"\\.\PhysicalDrive{num}"
                    items.append({
                        "path": path,
                        "label": f"Disk {num} — {model} ({gib:.1f} GiB) [USB]",
                        "mounted": True,
                        "mountInfo": f"Disk {num}",
                    })
            except Exception:
                pass
        self._usb_disks = items
        self.usbDisksChanged.emit()

    def _unmount_usb(self, disk_path: str) -> tuple[bool, str]:
        if platform.system() != "Linux":
            return True, ""
        try:
            out = subprocess.check_output(["lsblk", "-ln", "-o", "PATH,MOUNTPOINT", disk_path], text=True)
            parts = [ln.split()[0] for ln in out.splitlines() if len(ln.split()) >= 2]
            for p in parts:
                r = subprocess.run(["udisksctl", "unmount", "-b", p], capture_output=True, text=True)
                if r.returncode != 0:
                    r2 = subprocess.run(["pkexec", "umount", p], capture_output=True, text=True)
                    if r2.returncode != 0:
                        return False, f"無法卸載 {p}：{r2.stderr.strip()}"
            return True, ""
        except Exception as e:
            return False, str(e)

    def _ensure_qemu(self) -> tuple[str, dict | None, str]:
        """Return (qemu_path, cleanup_info_or_None, error_msg).
        If QEMU is already installed on the system, cleanup_info is None (never uninstall).
        If missing on Linux/Windows, installs temporarily and returns cleanup_info.
        """
        existing = _find_system_qemu()
        if existing:
            return existing, None, ""

        sys_name = platform.system()
        if sys_name == "Linux":
            self.taskStatus.emit(True, "未偵測到 QEMU，正在為您自動安裝臨時 QEMU 環境（結束後將自動清理）...")
            pkg_mgrs = [
                ("pacman", ["pkexec", "pacman", "-S", "--noconfirm", "--needed", "qemu-desktop", "edk2-ovmf"],
                 ["pkexec", "pacman", "-Rs", "--noconfirm", "qemu-desktop", "edk2-ovmf"]),
                ("apt-get", ["pkexec", "apt-get", "install", "-y", "qemu-system-x86", "ovmf"],
                 ["pkexec", "apt-get", "remove", "-y", "qemu-system-x86", "ovmf"]),
                ("dnf", ["pkexec", "dnf", "install", "-y", "qemu-system-x86-core", "edk2-ovmf"],
                 ["pkexec", "dnf", "remove", "-y", "qemu-system-x86-core", "edk2-ovmf"]),
            ]
            for mgr, inst_cmd, rm_cmd in pkg_mgrs:
                if shutil.which(mgr):
                    r = subprocess.run(inst_cmd, capture_output=True, text=True)
                    if r.returncode == 0 and _find_system_qemu():
                        return _find_system_qemu(), {"rm_cmd": rm_cmd}, ""
                    return "", None, f"自動安裝 QEMU 失敗：{r.stderr.strip() or r.stdout.strip()}"
            return "", None, "找不到支援的套件管理器（pacman / apt-get / dnf），請手動安裝 QEMU 與 OVMF。"

        if sys_name == "Windows":
            self.taskStatus.emit(True, "未偵測到 QEMU，正在直接下載 Windows 版 QEMU 安裝包（結束後將自動清理）...")
            try:
                base_url = "https://qemu.weilnetz.de/w64/"
                req = urllib.request.Request(base_url, headers={"User-Agent": "VelOS-Desktop-Launcher"})
                with urllib.request.urlopen(req, timeout=20) as resp:
                    html = resp.read().decode("utf-8", errors="ignore")
                exes = sorted(re.findall(r'qemu-w64-setup-\d+\.exe', html))
                if not exes:
                    return "", None, "無法從 qemu.weilnetz.de 取得 Windows 版 QEMU 下載連結，請手動安裝 QEMU。"
                exe_url = base_url + exes[-1]
                tmp_dir = Path(os.environ.get("TEMP", str(APP_DIR))) / "velos-qemu"
                shutil.rmtree(tmp_dir, ignore_errors=True)
                tmp_dir.mkdir(parents=True, exist_ok=True)
                setup_exe = tmp_dir / exes[-1]
                urllib.request.urlretrieve(exe_url, setup_exe)

                self.taskStatus.emit(True, "正在靜默安裝臨時 QEMU 環境...")
                r = subprocess.run([str(setup_exe), "/S", f"/D={tmp_dir}"], capture_output=True, text=True)
                q = tmp_dir / "qemu-system-x86_64.exe"
                if r.returncode == 0 and q.is_file():
                    return str(q), {"rm_dir": str(tmp_dir)}, ""
                return "", None, f"安裝臨時 QEMU 失敗（退出碼 {r.returncode}）。"
            except Exception as e:
                return "", None, f"下載或安裝 QEMU 失敗：{e}"

        return "", None, "不支援的作業系統"

    @staticmethod
    def _cleanup_temp_qemu(cleanup_info):
        if not cleanup_info:
            return
        if cleanup_info.get("rm_cmd"):
            subprocess.run(cleanup_info["rm_cmd"], capture_output=True)
        if cleanup_info.get("rm_dir"):
            rm_p = Path(cleanup_info["rm_dir"])
            uninst = rm_p / "qemu-uninstall.exe"
            if uninst.is_file():
                subprocess.run([str(uninst), "/S"], capture_output=True)
            shutil.rmtree(rm_p, ignore_errors=True)

    def _build_qemu_cmd(self, qemu: str, iso_p: Path, drive_arg: str, mode_tag: str) -> tuple[list[str], str]:
        cmd = [
            qemu, "-m", "4096", "-smp", "4",
            "-smbios", f"type=11,value=VELOS_DESKTOP_MODE={mode_tag}",
            "-drive", drive_arg,
            "-cdrom", str(iso_p), "-boot", "d",
        ]
        fw = _find_uefi_fw(qemu)
        if fw:
            cmd.extend(["-drive", f"if=pflash,format=raw,readonly=on,file={fw}"])

        sys_name = platform.system()
        notice = ""
        if sys_name == "Linux":
            if Path("/dev/kvm").exists():
                cmd.extend(["-enable-kvm", "-cpu", "host"])
            else:
                cmd.extend(["-accel", "tcg"])
                notice = "（未偵測到 KVM 硬體虛擬化，已改用相容模式，速度較慢）"
            cmd.extend(["-device", "virtio-vga-gl", "-display", "gtk,gl=on"])
        elif sys_name == "Windows":
            cmd.extend(["-accel", "whpx,kernel-irqchip=off", "-accel", "tcg"])
        return cmd, notice

    @Slot(str, str)
    def create_installer_usb(self, iso_path, disk_path):
        """Mode 1 (Default): Write Ventoy + VelOS.iso directly to USB without QEMU."""
        def _worker():
            iso_p = Path(iso_path.strip())
            if not iso_path.strip() or not iso_p.is_file():
                self.taskFinished.emit(False, "請先選擇有效的 VelOS-*.iso 映像檔。")
                return
            if not disk_path:
                self.taskFinished.emit(False, "請先選擇一支目標 USB 隨身碟。")
                return

            if platform.system() != "Linux":
                self.taskFinished.emit(False, "Windows 端免 QEMU 直寫 Ventoy 請使用官方 Ventoy2Disk.exe 選擇該隨身碟後將 VelOS.iso 複製到 /ventoy/Images/ISO/VelOS.iso。")
                return

            ok_umount, um_err = self._unmount_usb(disk_path)
            if not ok_umount:
                self.taskFinished.emit(False, um_err)
                return

            try:
                self.taskStatus.emit(True, "正在從 GitHub 取得最新版 Ventoy...")
                req = urllib.request.Request(
                    "https://api.github.com/repos/ventoy/Ventoy/releases/latest",
                    headers={"User-Agent": "VelOS-Desktop-Launcher"}
                )
                with urllib.request.urlopen(req, timeout=15) as resp:
                    rel = json.loads(resp.read().decode("utf-8"))
                url = next((a["browser_download_url"] for a in rel.get("assets", []) if a["name"].endswith("linux.tar.gz")), "")
                if not url:
                    self.taskFinished.emit(False, "無法取得最新版 Ventoy 下載連結。")
                    return

                vtoy_tmp = Path("/tmp/velos-ventoy-dl")
                shutil.rmtree(vtoy_tmp, ignore_errors=True)
                vtoy_tmp.mkdir(parents=True, exist_ok=True)
                tgz = vtoy_tmp / "ventoy.tar.gz"
                urllib.request.urlretrieve(url, tgz)
                subprocess.check_call(["tar", "-xzf", str(tgz), "-C", str(vtoy_tmp)])

                self.taskStatus.emit(True, f"正在格式化隨身碟 {disk_path} 並寫入 Ventoy + VelOS.iso...")
                data_part = f"{disk_path}p1" if ("nvme" in disk_path or "mmcblk" in disk_path) else f"{disk_path}1"
                script = f"""
set -euo pipefail
VTOY_SCRIPT=$(find "{vtoy_tmp}" -maxdepth 3 -type f -name "Ventoy2Disk.sh" | head -n1)
(cd "$(dirname "$VTOY_SCRIPT")" && printf 'y\\ny\\n' | bash ./Ventoy2Disk.sh -I -g "{disk_path}")
partprobe "{disk_path}" && sleep 2
mkdir -p /mnt/velos-usb-inst
mount "{data_part}" /mnt/velos-usb-inst
mkdir -p /mnt/velos-usb-inst/ventoy/Images/ISO
cp -f "{iso_p}" /mnt/velos-usb-inst/ventoy/Images/ISO/VelOS.iso
sync
umount /mnt/velos-usb-inst
rmdir /mnt/velos-usb-inst || true
"""
                r = subprocess.run(["pkexec", "bash", "-c", script], capture_output=True, text=True)
                if r.returncode != 0:
                    self.taskFinished.emit(False, f"寫入失敗：{r.stderr.strip() or r.stdout.strip()}")
                    return
                self.taskFinished.emit(True, f"VelOS 安裝碟已製作完成！（{disk_path}）\n重開機從該隨身碟啟動即可安裝 VelOS。")
            except Exception as e:
                self.taskFinished.emit(False, f"製作安裝碟失敗：{e}")

        threading.Thread(target=_worker, daemon=True).start()

    @Slot(str, str)
    def launch_usb_portable_mode(self, iso_path, disk_path):
        def _worker():
            iso_p = Path(iso_path.strip())
            if not iso_path.strip() or not iso_p.is_file():
                self.taskFinished.emit(False, "請先選擇有效的 VelOS-*.iso 映像檔。")
                return
            if not disk_path:
                self.taskFinished.emit(False, "請先選擇一支目標 USB 隨身碟。")
                return

            ok_umount, um_err = self._unmount_usb(disk_path)
            if not ok_umount:
                self.taskFinished.emit(False, um_err)
                return

            qemu, cleanup_info, err = self._ensure_qemu()
            if not qemu:
                self.taskFinished.emit(False, err)
                return

            cmd, notice = self._build_qemu_cmd(qemu, iso_p, f"file={disk_path},format=raw,if=virtio", "usb")
            self.taskStatus.emit(True, f"正在安裝視窗執行 VelOS 隨身系統安裝...{notice}")
            try:
                sys_name = platform.system()
                if sys_name == "Linux" and hasattr(os, "geteuid") and os.geteuid() != 0:
                    env_vars = [
                        f"{k}={os.environ[k]}"
                        for k in ("DISPLAY", "WAYLAND_DISPLAY", "XDG_RUNTIME_DIR", "DBUS_SESSION_BUS_ADDRESS")
                        if k in os.environ
                    ]
                    proc = subprocess.Popen(["pkexec", "env", *env_vars, *cmd])
                elif sys_name == "Windows":
                    import ctypes
                    if not ctypes.windll.shell32.IsUserAnAdmin():
                        arg_str = " ".join(f'"{a}"' for a in cmd[1:])
                        proc = subprocess.Popen([
                            "powershell", "-NoProfile", "-Command",
                            f"Start-Process -FilePath '{cmd[0]}' -ArgumentList '{arg_str}' -Verb RunAs -Wait"
                        ])
                    else:
                        proc = subprocess.Popen(cmd)
                else:
                    proc = subprocess.Popen(cmd)
                proc.wait()
                self.taskFinished.emit(True, "隨身系統安裝視窗已結束。")
            except Exception as e:
                self.taskFinished.emit(False, f"啟動失敗：{e}")
            finally:
                if cleanup_info:
                    self.taskStatus.emit(True, "正在清理臨時安裝的 QEMU 環境...")
                    self._cleanup_temp_qemu(cleanup_info)

        threading.Thread(target=_worker, daemon=True).start()

    @Slot(str, str, int)
    def launch_vhd_mode(self, iso_path, out_dir, size_gib):
        def _worker():
            iso_p = Path(iso_path.strip())
            if not iso_path.strip() or not iso_p.is_file():
                self.taskFinished.emit(False, "請先選擇有效的 VelOS-*.iso 映像檔。")
                return
            if size_gib < 32:
                self.taskFinished.emit(False, "隨身系統映像大小不可小於 32 GiB。")
                return

            qemu, cleanup_info, err = self._ensure_qemu()
            if not qemu:
                self.taskFinished.emit(False, err)
                return

            target_dir = Path(out_dir.strip() or self.defaultVhdDir)
            target_dir.mkdir(parents=True, exist_ok=True)
            raw_tmp = target_dir / "VelOS-Portable.raw.tmp"
            final_vtoy = target_dir / "VelOS-Portable.vhd.vtoy"
            with open(raw_tmp, "wb") as f:
                f.truncate(int(size_gib) * 1024 * 1024 * 1024)

            cmd, notice = self._build_qemu_cmd(qemu, iso_p, f"file={raw_tmp},format=raw,if=virtio", "vhd")
            self.taskStatus.emit(True, f"已啟動安裝視窗，完成後將自動封裝為 VelOS-Portable.vhd.vtoy...{notice}")
            try:
                proc = subprocess.Popen(cmd)
                rc = proc.wait()
                if rc == 0 and raw_tmp.exists():
                    _append_vhd_footer(raw_tmp, size_gib)
                    if final_vtoy.exists():
                        final_vtoy.unlink()
                    raw_tmp.rename(final_vtoy)
                    self.taskFinished.emit(True, f"已完成並封裝為 Ventoy 映像：{final_vtoy}")
                else:
                    self.taskFinished.emit(False, f"安裝視窗已結束（退出碼 {rc}），暫存檔保留於：{raw_tmp}")
            except Exception as e:
                self.taskFinished.emit(False, f"封裝 VHD 失敗：{e}")
            finally:
                if cleanup_info:
                    self.taskStatus.emit(True, "正在清理臨時安裝的 QEMU 環境...")
                    self._cleanup_temp_qemu(cleanup_info)

        threading.Thread(target=_worker, daemon=True).start()


def main():
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    app = QGuiApplication(sys.argv)
    engine = QQmlApplicationEngine()

    backend = LauncherBackend(app)
    engine.rootContext().setContextProperty("launcherBackend", backend)

    qml_file = APP_DIR / "launcher.qml"
    engine.load(str(qml_file))
    if not engine.rootObjects():
        sys.exit(-1)

    sys.exit(app.exec())


if __name__ == "__main__":
    main()

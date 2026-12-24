#!/usr/bin/env python3
"""VelOS Desktop Tool — Material 3 QML launcher (Windows & Linux x86_64).
- Downloads latest VelOS Release ISO (single .iso or split .iso.7z.*) on demand with progress & cancel.
- Supports multi-select USB Ventoy setup (VelOS Installer, VelOS Portable VHD, Arch Rescue) with non-destructive Ventoy detection/upgrade.
- Supports local VHD image creation or booting existing .vhd.vtoy images in QEMU.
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
from PySide6.QtGui import QFont, QFontDatabase, QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

APP_DIR = Path(__file__).resolve().parent
VELOS_RELEASE_API = "https://api.github.com/repos/velade/VelOS/releases?per_page=30"
VENTOY_RELEASE_API = "https://api.github.com/repos/ventoy/Ventoy/releases/latest"
ARCH_ISO_URLS = [
    "https://geo.mirror.pkgbuild.com/iso/latest/archlinux-x86_64.iso",
    "https://mirror.rackspace.com/archlinux/iso/latest/archlinux-x86_64.iso",
]

VHD_LOCALE_TEXT = {
    "zh_TW": {
        "portable_alias": "啟動 VelOS Portable",
        "iso_alias": "安裝/維護 VelOS",
        "arch_alias": "維護 Arch/VelOS",
    },
    "zh_CN": {
        "portable_alias": "启动 VelOS Portable",
        "iso_alias": "安装/维护 VelOS",
        "arch_alias": "维护 Arch/VelOS",
    },
    "en_US": {
        "portable_alias": "Boot VelOS Portable",
        "iso_alias": "Install / Rescue VelOS",
        "arch_alias": "Maintain Arch/VelOS",
    },
    "ja_JP": {
        "portable_alias": "VelOS Portable を起動",
        "iso_alias": "VelOS インストール/保守",
        "arch_alias": "Arch/VelOS メンテナンス",
    },
    "ko_KR": {
        "portable_alias": "VelOS Portable 부팅",
        "iso_alias": "VelOS 설치/복구",
        "arch_alias": "Arch/VelOS 유지보수",
    },
    "de_DE": {
        "portable_alias": "VelOS Portable starten",
        "iso_alias": "VelOS installieren / warten",
        "arch_alias": "Arch/VelOS Wartung",
    },
    "fr_FR": {
        "portable_alias": "Démarrer VelOS Portable",
        "iso_alias": "Installer / Réparer VelOS",
        "arch_alias": "Maintenance Arch/VelOS",
    },
    "es_ES": {
        "portable_alias": "Iniciar VelOS Portable",
        "iso_alias": "Instalar / Reparar VelOS",
        "arch_alias": "Mantenimiento Arch/VelOS",
    },
    "ru_RU": {
        "portable_alias": "Загрузить VelOS Portable",
        "iso_alias": "Установка / Восстановление VelOS",
        "arch_alias": "Обслуживание Arch/VelOS",
    },
}


class CancelledError(Exception):
    pass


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


def _append_vhd_footer(raw_path: Path, size_gb: int):
    size_bytes = int(size_gb) * 1000 * 1000 * 1000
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


def _norm_vtoy_path(p: str) -> str:
    return "/" + str(p or "").replace("\\", "/").strip().lstrip("/").lower()


def _norm_vtoy_name(k: str) -> str:
    return Path(str(k or "").replace("\\", "/").strip()).name.lower()


def _parse_velos_version(text: str) -> tuple[int, ...] | None:
    """Parse VelOS release/ISO version (e.g. v2026.12.19-0652) into a comparable tuple."""
    if not text:
        return None
    m = re.search(r"(\d{4})\.(\d{1,2})\.(\d{1,2})(?:[-._](\d{1,6}))?", text)
    if m:
        return tuple(int(g) if g is not None else 0 for g in m.groups())
    m = re.search(r"\bv?(\d+)\.(\d+)(?:\.(\d+))?(?:[-._](\d+))?\b", text)
    if m:
        return tuple(int(g) if g is not None else 0 for g in m.groups())
    return None


def _setup_ventoy_config(
    mnt_dir: Path,
    lang: str = "zh_TW",
    has_portable: bool = False,
    has_velos: bool = False,
    has_arch: bool = False,
    preserve_existing: bool = False,
):
    ventoy_dir = mnt_dir / "ventoy"
    ventoy_dir.mkdir(parents=True, exist_ok=True)
    vjson_path = ventoy_dir / "ventoy.json"

    cfg = {}
    if vjson_path.is_file():
        try:
            cfg = json.loads(vjson_path.read_text(encoding="utf-8"))
        except Exception:
            cfg = {}

    loc = VHD_LOCALE_TEXT.get(lang, VHD_LOCALE_TEXT["en_US"])
    portable_rel = "/ventoy/Images/System/VelOS-Portable.vhd.vtoy"
    velos_rel = "/ventoy/Images/ISO/VelOS.iso"
    arch_rel = "/ventoy/Images/ISO/archlinux.iso"

    if not preserve_existing:
        # Fresh Ventoy install: check files on disk and apply full VelOS config & theme
        if (mnt_dir / portable_rel.lstrip("/")).is_file():
            has_portable = True
        if (mnt_dir / velos_rel.lstrip("/")).is_file():
            has_velos = True
        if (mnt_dir / arch_rel.lstrip("/")).is_file():
            has_arch = True

        controls = cfg.get("control", [])
        ctrl_map = {}
        for item in controls:
            if isinstance(item, dict):
                ctrl_map.update(item)
        ctrl_map.setdefault("VTOY_WIN11_BYPASS_CHECK", "0")
        ctrl_map.setdefault("VTOY_WIN11_BYPASS_NRO", "0")
        ctrl_map["VTOY_LINUX_REMOUNT"] = "1"
        ctrl_map.setdefault("VTOY_SECONDARY_BOOT_MENU", "0")
        ctrl_map["VTOY_MENU_LANGUAGE"] = lang
        ctrl_map["VTOY_DEFAULT_SEARCH_ROOT"] = "/ventoy/Images"
        cfg["control"] = [{k: v} for k, v in ctrl_map.items()]

        cfg["theme"] = {
            "file": "/ventoy/vel_theme/theme.txt",
            "gfxmode": "max",
            "fonts": [
                "/ventoy/PingFangTC-Regular.otf"
            ],
        }

    ordered_items = []
    if has_portable:
        ordered_items.append((portable_rel, loc["portable_alias"], "velos"))
    if has_velos:
        ordered_items.append((velos_rel, loc["iso_alias"], "velos"))
    if has_arch:
        ordered_items.append((arch_rel, loc["arch_alias"], "archcraft"))

    managed_rels_norm = {_norm_vtoy_path(rel) for rel, _, _ in ordered_items}
    managed_names_norm = {_norm_vtoy_name(Path(rel).name) for rel, _, _ in ordered_items}

    old_aliases = []
    seen_alias = set()
    for e in cfg.get("menu_alias", []):
        if not isinstance(e, dict):
            continue
        norm_img = _norm_vtoy_path(e.get("image", ""))
        if norm_img in managed_rels_norm or norm_img in seen_alias:
            continue
        seen_alias.add(norm_img)
        old_aliases.append(e)

    old_classes = []
    seen_class = set()
    for e in cfg.get("menu_class", []):
        if not isinstance(e, dict):
            continue
        norm_key = _norm_vtoy_name(e.get("key", ""))
        if norm_key in managed_names_norm or norm_key in seen_class:
            continue
        seen_class.add(norm_key)
        old_classes.append(e)

    if preserve_existing:
        # Put VelOS Portable first if selected; append other newly selected items while preserving user entries
        new_head = [{"image": rel, "alias": al} for rel, al, _ in ordered_items if rel == portable_rel]
        new_tail = [{"image": rel, "alias": al} for rel, al, _ in ordered_items if rel != portable_rel]
        cfg["menu_alias"] = new_head + old_aliases + new_tail
        cfg["menu_class"] = old_classes + [{"key": Path(rel).name, "class": cls} for rel, _, cls in ordered_items]
        if isinstance(cfg.get("image_list"), list):
            existing_imgs = []
            seen_imgs = set()
            for x in cfg["image_list"]:
                norm_x = _norm_vtoy_path(x)
                if norm_x in seen_imgs:
                    continue
                seen_imgs.add(norm_x)
                existing_imgs.append(x)
            for rel, _, _ in ordered_items:
                norm_rel = _norm_vtoy_path(rel)
                if norm_rel not in seen_imgs:
                    seen_imgs.add(norm_rel)
                    if rel == portable_rel:
                        existing_imgs.insert(0, rel)
                    else:
                        existing_imgs.append(rel)
            cfg["image_list"] = existing_imgs
    else:
        old_imgs = []
        seen_imgs = set(managed_rels_norm)
        for x in cfg.get("image_list", []):
            norm_x = _norm_vtoy_path(x)
            if norm_x in seen_imgs:
                continue
            seen_imgs.add(norm_x)
            old_imgs.append(x)
        cfg["menu_alias"] = [{"image": rel, "alias": al} for rel, al, _ in ordered_items] + old_aliases
        cfg["menu_class"] = [{"key": Path(rel).name, "class": cls} for rel, _, cls in ordered_items] + old_classes
        cfg["image_list"] = [rel for rel, _, _ in ordered_items] + old_imgs

    vjson_path.write_text(json.dumps(cfg, indent=4, ensure_ascii=False) + "\n", encoding="utf-8")

    # Copy Ventoy theme/font (fresh install) or only missing icons into user's configured theme (existing Ventoy)
    for src_root in (APP_DIR / "ventoy", APP_DIR.parent.parent / "configs" / "ventoy"):
        if not src_root.is_dir():
            continue
        if not preserve_existing:
            src_theme = src_root / "vel_theme"
            dst_theme = ventoy_dir / "vel_theme"
            if src_theme.is_dir() and not dst_theme.exists():
                shutil.copytree(src_theme, dst_theme)
            src_font = src_root / "PingFangTC-Regular.otf"
            dst_font = ventoy_dir / "PingFangTC-Regular.otf"
            if src_font.is_file() and not dst_font.exists():
                shutil.copy2(src_font, dst_font)
        else:
            theme_cfg = cfg.get("theme")
            theme_file = theme_cfg.get("file", "") if isinstance(theme_cfg, dict) else ""
            if theme_file:
                icons_dir = (mnt_dir / theme_file.lstrip("/")).parent / "icons"
                icons_dir.mkdir(parents=True, exist_ok=True)
                src_icons = src_root / "vel_theme" / "icons"
                needed_icons = set()
                if has_portable or has_velos:
                    needed_icons.add("velos.png")
                if has_arch:
                    needed_icons.add("archcraft.png")
                for icon_name in needed_icons:
                    src_icon = src_icons / icon_name
                    dst_icon = icons_dir / icon_name
                    if src_icon.is_file() and not dst_icon.exists():
                        shutil.copy2(src_icon, dst_icon)
        break


def _ver_tuple(ver_str: str) -> tuple[int, ...]:
    nums = re.findall(r"\d+", ver_str or "")
    return tuple(int(x) for x in nums) if nums else (0,)


class LauncherBackend(QObject):
    usbDisksChanged = Signal()
    taskStatus = Signal(bool, str)                # (busy, message)
    taskFinished = Signal(bool, str)              # (ok, message)
    downloadProgress = Signal(float, str)         # (0.0..1.0, detail)
    ventoyCheckResult = Signal(bool, str, bool, str)  # (has_ventoy, installed_ver, has_update, latest_ver)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._usb_disks = []
        self._cancel_event = threading.Event()
        self.refresh_usb_disks()

    @Property(str, constant=True)
    def osName(self):
        return platform.system()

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

    @Slot(str, result=bool)
    def is_existing_vhd_file(self, path_str):
        p = Path((path_str or "").strip())
        return p.is_file() and p.name.endswith((".vhd.vtoy", ".vhd"))

    @Slot()
    def cancel_task(self):
        self._cancel_event.set()

    @Slot(str, result=int)
    def get_folder_avail_gib(self, folder_path):
        try:
            p = Path(folder_path.strip() or str(Path.home()))
            if p.is_file():
                p = p.parent
            while not p.exists() and p != p.parent:
                p = p.parent
            free_b = shutil.disk_usage(p).free
            return max(0, int((free_b - 500 * 1000 * 1000) // (1000 ** 3)))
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
                    gb = int(d.get("size") or 0) / (1000 ** 3)
                    model = (d.get("model") or "USB Drive").strip()
                    path = f"/dev/{name}"
                    mounts = [ch["mountpoint"] for ch in (d.get("children", []) or []) if ch.get("mountpoint")]
                    items.append({
                        "path": path,
                        "label": f"{path} — {model} ({gb:.1f} GB) [USB]",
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
                    gb = int(d.get("Size") or 0) / (1000 ** 3)
                    model = d.get("FriendlyName") or "USB Drive"
                    path = rf"\\.\PhysicalDrive{num}"
                    items.append({
                        "path": path,
                        "label": f"Disk {num} — {model} ({gb:.1f} GB) [USB]",
                        "mounted": True,
                        "mountInfo": f"Disk {num}",
                    })
            except Exception:
                pass
        self._usb_disks = items
        self.usbDisksChanged.emit()

    def _detect_ventoy_linux(self, disk_path: str) -> tuple[bool, str]:
        """Detect if VTOYEFI exists on disk_path and try to read its Ventoy version."""
        try:
            out = subprocess.check_output(
                ["lsblk", "-J", "-o", "NAME,PATH,PARTLABEL,LABEL,MOUNTPOINT", disk_path],
                text=True
            )
            data = json.loads(out)
            children = []
            for blk in data.get("blockdevices", []):
                children.extend(blk.get("children") or [])
            vtoy_part = None
            for ch in children:
                plabel = (ch.get("partlabel") or "").upper()
                label = (ch.get("label") or "").upper()
                if plabel == "VTOYEFI" or label == "VTOYEFI":
                    vtoy_part = ch
                    break
            if not vtoy_part:
                return False, ""

            mnt = vtoy_part.get("mountpoint")
            mounted_here = False
            if not mnt:
                r = subprocess.run(
                    ["udisksctl", "mount", "-b", vtoy_part["path"], "--no-user-interaction"],
                    capture_output=True, text=True
                )
                if r.returncode == 0:
                    m = re.search(r"at\s+(/[^\s.]+)", r.stdout)
                    if m:
                        mnt = m.group(1)
                        mounted_here = True

            ver = ""
            if mnt:
                for rel_file in ("ventoy/version", "grub/grub.cfg"):
                    fp = Path(mnt) / rel_file
                    if fp.is_file():
                        txt = fp.read_text(encoding="utf-8", errors="ignore")
                        if rel_file == "ventoy/version":
                            ver = txt.strip().splitlines()[0].strip()
                            break
                        m = re.search(r'VENTOY_VERSION\s*=\s*"?([0-9.]+)"?', txt)
                        if m:
                            ver = m.group(1)
                            break
                if mounted_here:
                    subprocess.run(["udisksctl", "unmount", "-b", vtoy_part["path"]], capture_output=True)
            return True, ver
        except Exception:
            return False, ""

    @Slot(str)
    def inspect_usb_ventoy(self, disk_path):
        def _worker():
            if not disk_path:
                self.ventoyCheckResult.emit(False, "", False, "")
                return
            has_vtoy = False
            inst_ver = ""
            if platform.system() == "Linux":
                has_vtoy, inst_ver = self._detect_ventoy_linux(disk_path)
            elif platform.system() == "Windows":
                try:
                    num = re.search(r"(\d+)$", disk_path)
                    if num:
                        out = subprocess.check_output(
                            ["powershell", "-NoProfile", "-Command",
                             f"Get-Partition -DiskNumber {num.group(1)} | Get-Volume | Select-Object FileSystemLabel | ConvertTo-Json"],
                            text=True
                        )
                        if "VTOYEFI" in out.upper():
                            has_vtoy = True
                except Exception:
                    pass

            latest_ver = ""
            has_update = False
            if has_vtoy:
                try:
                    req = urllib.request.Request(
                        VENTOY_RELEASE_API,
                        headers={"User-Agent": "VelOS-Desktop-Launcher"}
                    )
                    with urllib.request.urlopen(req, timeout=10) as resp:
                        rel = json.loads(resp.read().decode("utf-8"))
                    latest_ver = (rel.get("tag_name") or "").lstrip("vV")
                    if inst_ver and latest_ver and _ver_tuple(latest_ver) > _ver_tuple(inst_ver):
                        has_update = True
                except Exception:
                    pass

            self.ventoyCheckResult.emit(has_vtoy, inst_ver, has_update, latest_ver)

        threading.Thread(target=_worker, daemon=True).start()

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

    def _download_file(self, url: str, dest: Path, label: str, base_done: int = 0, grand_total: int = 0) -> int:
        import time
        req = urllib.request.Request(url, headers={"User-Agent": "VelOS-Desktop-Launcher"})
        tmp = dest.with_suffix(dest.suffix + ".part")
        with urllib.request.urlopen(req, timeout=30) as resp:
            file_total = int(resp.headers.get("Content-Length") or 0)
            eff_total = grand_total or file_total
            done = 0
            t0 = time.monotonic()
            with open(tmp, "wb") as f:
                while True:
                    if self._cancel_event.is_set():
                        raise CancelledError("使用者已取消下載")
                    chunk = resp.read(131072)
                    if not chunk:
                        break
                    f.write(chunk)
                    done += len(chunk)
                    elapsed = max(0.1, time.monotonic() - t0)
                    speed_mb = (done / (1000 * 1000)) / elapsed
                    overall_done = base_done + done
                    frac = min(1.0, overall_done / eff_total) if eff_total > 0 else 0.0
                    done_mb = overall_done / (1000 * 1000)
                    tot_mb = eff_total / (1000 * 1000)
                    detail = f"{label} ({done_mb:.1f} / {tot_mb:.1f} MB · {speed_mb:.1f} MB/s)" if eff_total > 0 else f"{label} ({done_mb:.1f} MB)"
                    self.downloadProgress.emit(frac, detail)
        tmp.replace(dest)
        return done

    @staticmethod
    def _find_local_isos(prefix: str) -> list[Path]:
        found: list[Path] = []
        seen: set[Path] = set()
        for search_dir in (APP_DIR, APP_DIR.parent, Path.cwd()):
            if not search_dir.is_dir():
                continue
            for p in search_dir.iterdir():
                try:
                    rp = p.resolve()
                except Exception:
                    rp = p
                if (
                    rp not in seen
                    and p.is_file()
                    and p.name.lower().startswith(prefix)
                    and p.name.lower().endswith(".iso")
                    and p.stat().st_size > 100 * 1000 * 1000
                ):
                    seen.add(rp)
                    found.append(p)
        return found

    @classmethod
    def _find_local_iso(cls, prefix: str) -> Path | None:
        matches = sorted(cls._find_local_isos(prefix), key=lambda p: p.name, reverse=True)
        return matches[0] if matches else None

    @classmethod
    def _find_best_local_velos_iso(cls) -> tuple[Path | None, tuple[int, ...] | None]:
        candidates = cls._find_local_isos("velos")
        if not candidates:
            return None, None
        candidates.sort(
            key=lambda p: (
                1 if _parse_velos_version(p.name) is not None else 0,
                _parse_velos_version(p.name) or (),
                p.name.lower(),
            ),
            reverse=True,
        )
        best = candidates[0]
        return best, _parse_velos_version(best.name)

    def _download_velos_iso(self) -> Path:
        local_iso, local_ver = self._find_best_local_velos_iso()

        self.taskStatus.emit(True, "正在從 GitHub 取得最新 VelOS Release 資訊...")
        try:
            req = urllib.request.Request(VELOS_RELEASE_API, headers={"User-Agent": "VelOS-Desktop-Launcher"})
            with urllib.request.urlopen(req, timeout=20) as resp:
                raw_data = json.loads(resp.read().decode("utf-8"))
        except Exception:
            if local_iso:
                self.downloadProgress.emit(1.0, f"無法連線至 GitHub，改用本機映像：{local_iso.name}")
                return local_iso
            raise

        releases = raw_data if isinstance(raw_data, list) else [raw_data]
        rel = None
        for item in releases:
            if not isinstance(item, dict) or item.get("draft") or item.get("prerelease"):
                continue
            item_assets = item.get("assets") or []
            has_iso = any(
                (a.get("name") or "").lower().endswith(".iso") or ".iso.7z." in (a.get("name") or "").lower()
                for a in item_assets
            )
            if has_iso:
                rel = item
                break

        if not rel:
            if local_iso:
                self.downloadProgress.emit(1.0, f"線上未找到含 ISO 的 Release，改用本機映像：{local_iso.name}")
                return local_iso
            raise RuntimeError("線上未找到包含 VelOS ISO 映像的 Release。")

        tag = rel.get("tag_name") or "latest"
        remote_ver = _parse_velos_version(tag)
        assets = rel.get("assets", [])
        cached_iso = APP_DIR / f"velos-{tag}.iso"

        # 若本機 ISO 版本號 >= 線上最新版（如自行打包尚未發布的版本），直接使用本機映像
        if local_iso and local_ver is not None and remote_ver is not None:
            if local_ver > remote_ver:
                self.downloadProgress.emit(1.0, f"已使用較新本機映像：{local_iso.name}（高於線上 {tag}）")
                return local_iso
            if local_ver == remote_ver:
                self.downloadProgress.emit(1.0, f"本機映像已是最新版本：{local_iso.name}")
                return local_iso
            self.taskStatus.emit(True, f"偵測到線上新版本 {tag}（本機為 {local_iso.name}），準備重新下載...")

        iso_asset = next((a for a in assets if a["name"].endswith(".iso")), None)
        split_assets = sorted(
            [a for a in assets if ".iso.7z." in a["name"]],
            key=lambda a: a["name"]
        )

        if iso_asset:
            expected_size = int(iso_asset.get("size") or 0)
            if cached_iso.is_file() and (expected_size == 0 or cached_iso.stat().st_size == expected_size):
                self.downloadProgress.emit(1.0, f"已使用本機映像：{cached_iso.name}")
                return cached_iso
            self.taskStatus.emit(True, f"正在下載 {iso_asset['name']}...")
            self._download_file(iso_asset["browser_download_url"], cached_iso, iso_asset["name"], 0, expected_size)
            return cached_iso

        if split_assets:
            if cached_iso.is_file() and cached_iso.stat().st_size > 100 * 1000 * 1000:
                self.downloadProgress.emit(1.0, f"已使用本機映像：{cached_iso.name}")
                return cached_iso

            seven_z = shutil.which("7z") or shutil.which("7zz") or shutil.which("7za")
            if not seven_z and platform.system() == "Windows":
                for c in (r"C:\Program Files\7-Zip\7z.exe", r"C:\Program Files (x86)\7-Zip\7z.exe"):
                    if Path(c).is_file():
                        seven_z = c
                        break
            if not seven_z:
                raise RuntimeError("偵測到分段壓縮 ISO，請先安裝 7-Zip (p7zip / 7z) 後再試。")

            grand_total = sum(int(a.get("size") or 0) for a in split_assets)
            base_done = 0
            part_paths = []
            for a in split_assets:
                p = APP_DIR / a["name"]
                sz = int(a.get("size") or 0)
                part_paths.append(p)
                if p.is_file() and sz > 0 and p.stat().st_size == sz:
                    base_done += sz
                    continue
                self.taskStatus.emit(True, f"正在下載 {a['name']}...")
                self._download_file(a["browser_download_url"], p, a["name"], base_done, grand_total)
                base_done += sz

            if self._cancel_event.is_set():
                raise CancelledError("使用者已取消下載")

            self.taskStatus.emit(True, "正在合併並解壓縮 VelOS ISO...")
            extract_dir = APP_DIR / f".extract-{tag}"
            shutil.rmtree(extract_dir, ignore_errors=True)
            extract_dir.mkdir(parents=True, exist_ok=True)
            subprocess.check_call([seven_z, "x", "-y", f"-o{extract_dir}", str(part_paths[0])])
            extracted_isos = list(extract_dir.glob("*.iso"))
            if not extracted_isos:
                raise RuntimeError("解壓縮後找不到 .iso 檔案。")
            extracted_isos[0].replace(cached_iso)
            shutil.rmtree(extract_dir, ignore_errors=True)
            for p in part_paths:
                p.unlink(missing_ok=True)
            return cached_iso

        raise RuntimeError(f"Release {tag} 中找不到可用的 .iso 或 .iso.7z.* 資源。")

    def _download_arch_iso(self) -> Path:
        local_arch = self._find_local_iso("archlinux")
        if local_arch:
            self.downloadProgress.emit(1.0, f"已自動識別本機映像：{local_arch.name}")
            return local_arch

        dest = APP_DIR / "archlinux-x86_64.iso"
        last_err = None
        for url in ARCH_ISO_URLS:
            try:
                head_req = urllib.request.Request(url, method="HEAD", headers={"User-Agent": "VelOS-Desktop-Launcher"})
                remote_len = 0
                try:
                    with urllib.request.urlopen(head_req, timeout=10) as hr:
                        remote_len = int(hr.headers.get("Content-Length") or 0)
                except Exception:
                    pass
                if dest.is_file() and remote_len > 0 and dest.stat().st_size == remote_len:
                    self.downloadProgress.emit(1.0, "已使用快取：archlinux-x86_64.iso")
                    return dest
                self.taskStatus.emit(True, "正在下載官方 Arch Linux 網路安裝鏡像...")
                self._download_file(url, dest, "archlinux-x86_64.iso", 0, remote_len)
                return dest
            except CancelledError:
                raise
            except Exception as e:
                last_err = e
        raise RuntimeError(f"下載 Arch Linux 官方鏡像失敗：{last_err}")

    def _ensure_qemu(self) -> tuple[str, dict | None, str]:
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

    def _run_qemu_with_vhd(self, iso_p: Path, target_vtoy: Path, size_gb: int, mode_tag: str):
        qemu, cleanup_info, err = self._ensure_qemu()
        if not qemu:
            raise RuntimeError(err)

        try:
            if target_vtoy.is_file():
                drive_arg = f"file={target_vtoy},format=vpc,if=virtio"
                cmd, notice = self._build_qemu_cmd(qemu, iso_p, drive_arg, mode_tag)
                self.taskStatus.emit(True, f"已開啟現有映像並啟動安裝精靈...{notice}")
                proc = subprocess.Popen(cmd)
                rc = proc.wait()
                if rc != 0:
                    raise RuntimeError(f"QEMU 已結束（退出碼 {rc}）")
            else:
                target_vtoy.parent.mkdir(parents=True, exist_ok=True)
                raw_tmp = target_vtoy.with_name("VelOS-Portable.raw.tmp")
                with open(raw_tmp, "wb") as f:
                    f.truncate(int(size_gb) * 1000 * 1000 * 1000)

                drive_arg = f"file={raw_tmp},format=raw,if=virtio"
                cmd, notice = self._build_qemu_cmd(qemu, iso_p, drive_arg, mode_tag)
                self.taskStatus.emit(True, f"已啟動安裝視窗，完成後將自動封裝為 {target_vtoy.name}...{notice}")
                proc = subprocess.Popen(cmd)
                rc = proc.wait()
                if rc == 0 and raw_tmp.exists():
                    _append_vhd_footer(raw_tmp, size_gb)
                    if target_vtoy.exists():
                        target_vtoy.unlink()
                    raw_tmp.rename(target_vtoy)
                else:
                    raise RuntimeError(f"安裝視窗已結束（退出碼 {rc}），暫存檔保留於：{raw_tmp}")
        finally:
            if cleanup_info:
                self.taskStatus.emit(True, "正在清理臨時安裝的 QEMU 環境...")
                self._cleanup_temp_qemu(cleanup_info)

    def _download_ventoy_linux(self) -> Path:
        self.taskStatus.emit(True, "正在從 GitHub 取得最新版 Ventoy...")
        req = urllib.request.Request(VENTOY_RELEASE_API, headers={"User-Agent": "VelOS-Desktop-Launcher"})
        with urllib.request.urlopen(req, timeout=15) as resp:
            rel = json.loads(resp.read().decode("utf-8"))
        url = next((a["browser_download_url"] for a in rel.get("assets", []) if a["name"].endswith("linux.tar.gz")), "")
        if not url:
            raise RuntimeError("無法取得最新版 Ventoy 下載連結。")

        vtoy_tmp = Path("/tmp/velos-ventoy-dl")
        shutil.rmtree(vtoy_tmp, ignore_errors=True)
        vtoy_tmp.mkdir(parents=True, exist_ok=True)
        tgz = vtoy_tmp / "ventoy.tar.gz"
        self._download_file(url, tgz, "Ventoy", 0, 0)
        subprocess.check_call(["tar", "-xzf", str(tgz), "-C", str(vtoy_tmp)])
        return vtoy_tmp

    @Slot(str, bool, bool, bool, bool, str, int, str, bool)
    def run_workflow(
        self,
        disk_path,
        opt_velos,
        opt_portable,
        opt_vhd,
        opt_arch,
        vhd_path_or_dir,
        vhd_size_gb,
        vtoy_lang,
        upgrade_ventoy,
    ):
        def _worker():
            self._cancel_event.clear()
            try:
                if not any((opt_velos, opt_portable, opt_vhd, opt_arch)):
                    self.taskFinished.emit(False, "請至少勾選一項要執行的工作。")
                    return

                need_usb = opt_velos or opt_portable or opt_arch
                if need_usb and not disk_path:
                    self.taskFinished.emit(False, "請先選擇一支目標 USB 隨身碟。")
                    return

                velos_iso = None
                arch_iso = None
                if opt_velos or opt_portable or opt_vhd:
                    velos_iso = self._download_velos_iso()
                if opt_arch:
                    arch_iso = self._download_arch_iso()

                if self._cancel_event.is_set():
                    raise CancelledError("使用者已取消任務")

                results = []

                if need_usb:
                    if platform.system() != "Linux":
                        raise RuntimeError("Windows 端請先使用官方 Ventoy2Disk.exe 準備隨身碟後再複製 ISO。")

                    has_vtoy, _ = self._detect_ventoy_linux(disk_path)
                    data_part = f"{disk_path}p1" if ("nvme" in disk_path or "mmcblk" in disk_path) else f"{disk_path}1"

                    if not has_vtoy or upgrade_ventoy:
                        # Try user-space udisksctl unmount first; any remaining mounts are handled inside the single pkexec block
                        self._unmount_usb(disk_path)
                        vtoy_tmp = self._download_ventoy_linux()
                        flag = "-u" if has_vtoy else "-I -g"
                        action_txt = "無損更新 Ventoy" if has_vtoy else f"格式化隨身碟 {disk_path} 並安裝 Ventoy"
                        self.taskStatus.emit(True, f"正在{action_txt}...")
                        vtoy_script = f"""
set -euo pipefail
for p in $(lsblk -ln -o PATH,MOUNTPOINT "{disk_path}" | awk 'NF>=2{{print $1}}'); do
    umount "$p" 2>/dev/null || true
done
VTOY_SCRIPT=$(find "{vtoy_tmp}" -maxdepth 3 -type f -name "Ventoy2Disk.sh" | head -n1)
(cd "$(dirname "$VTOY_SCRIPT")" && printf 'y\\ny\\n' | bash ./Ventoy2Disk.sh {flag} "{disk_path}")
partprobe "{disk_path}" && udevadm settle 2>/dev/null || sleep 2
"""
                        r = subprocess.run(["pkexec", "bash", "-c", vtoy_script], capture_output=True, text=True)
                        if r.returncode != 0:
                            raise RuntimeError(f"Ventoy 操作失敗：{r.stderr.strip() or r.stdout.strip()}")

                    # Mount data partition via udisksctl (no pkexec prompt) or reuse existing mountpoint
                    mnt_dir = None
                    mounted_via_pkexec = False
                    cur_mnt = subprocess.check_output(["lsblk", "-no", "MOUNTPOINT", data_part], text=True).strip()
                    if cur_mnt:
                        mnt_dir = Path(cur_mnt.splitlines()[0].strip())
                    else:
                        r_ud = subprocess.run(
                            ["udisksctl", "mount", "-b", data_part, "--no-user-interaction"],
                            capture_output=True, text=True
                        )
                        if r_ud.returncode == 0:
                            m = re.search(r"at\s+(/[^\n]+)", r_ud.stdout)
                            if m:
                                mnt_dir = Path(m.group(1).strip().rstrip("."))
                        if not mnt_dir:
                            mnt_dir = Path("/mnt/velos-usb-inst")
                            uid, gid = os.getuid(), os.getgid()
                            mnt_script = f"""
set -euo pipefail
mkdir -p "{mnt_dir}"
mount -o uid={uid},gid={gid} "{data_part}" "{mnt_dir}" 2>/dev/null || mount "{data_part}" "{mnt_dir}"
"""
                            r_mnt = subprocess.run(["pkexec", "bash", "-c", mnt_script], capture_output=True, text=True)
                            if r_mnt.returncode != 0:
                                raise RuntimeError(f"掛載隨身碟資料區失敗：{r_mnt.stderr.strip()}")
                            mounted_via_pkexec = True

                    try:
                        if opt_velos and velos_iso:
                            self.taskStatus.emit(True, "正在複製 VelOS.iso 到隨身碟...")
                            iso_dir = mnt_dir / "ventoy" / "Images" / "ISO"
                            iso_dir.mkdir(parents=True, exist_ok=True)
                            shutil.copy2(velos_iso, iso_dir / "VelOS.iso")
                            results.append("已寫入「安裝 VelOS」(/ventoy/Images/ISO/VelOS.iso)")

                        if opt_arch and arch_iso:
                            self.taskStatus.emit(True, "正在複製 archlinux.iso 到隨身碟...")
                            iso_dir = mnt_dir / "ventoy" / "Images" / "ISO"
                            iso_dir.mkdir(parents=True, exist_ok=True)
                            shutil.copy2(arch_iso, iso_dir / "archlinux.iso")
                            results.append("已寫入「維護 Arch/VelOS」(/ventoy/Images/ISO/archlinux.iso)")

                        if opt_portable and velos_iso:
                            sys_dir = mnt_dir / "ventoy" / "Images" / "System"
                            sys_dir.mkdir(parents=True, exist_ok=True)
                            usb_vtoy = sys_dir / "VelOS-Portable.vhd.vtoy"
                            avail_gb = self.get_folder_avail_gib(str(sys_dir))
                            use_gb = min(int(vhd_size_gb or 32), max(32, avail_gb)) if not usb_vtoy.is_file() else 32
                            self._run_qemu_with_vhd(velos_iso, usb_vtoy, use_gb, "vhd")
                            results.append("已建立「啟動 VelOS Portable」(/ventoy/Images/System/VelOS-Portable.vhd.vtoy)")

                        _setup_ventoy_config(
                            mnt_dir,
                            lang=vtoy_lang or "zh_TW",
                            has_portable=opt_portable,
                            has_velos=opt_velos,
                            has_arch=opt_arch,
                            preserve_existing=has_vtoy,
                        )
                        subprocess.run(["sync"], check=False)
                    finally:
                        if mounted_via_pkexec:
                            subprocess.run(
                                ["pkexec", "bash", "-c", f'umount "{mnt_dir}" && rmdir "{mnt_dir}" || true'],
                                capture_output=True
                            )
                        else:
                            subprocess.run(["udisksctl", "unmount", "-b", data_part], capture_output=True)

                if opt_vhd and velos_iso:
                    raw_path = Path((vhd_path_or_dir or "").strip() or self.defaultVhdDir)
                    if self.is_existing_vhd_file(str(raw_path)):
                        target_vtoy = raw_path
                    elif raw_path.name.endswith(".vhd.vtoy"):
                        target_vtoy = raw_path
                    else:
                        target_vtoy = raw_path / "VelOS-Portable.vhd.vtoy"

                    if not target_vtoy.is_file() and int(vhd_size_gb or 32) < 32:
                        raise RuntimeError("隨身系統映像大小不可小於 32 GB。")
                    self._run_qemu_with_vhd(velos_iso, target_vtoy, int(vhd_size_gb or 32), "vhd")
                    results.append(f"隨身系統映像已就緒：{target_vtoy}")

                self.taskFinished.emit(True, "\n".join(results) or "作業完成。")
            except CancelledError as ce:
                self.taskFinished.emit(False, str(ce))
            except Exception as e:
                self.taskFinished.emit(False, f"執行失敗：{e}")

        threading.Thread(target=_worker, daemon=True).start()


def main():
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    app = QGuiApplication(sys.argv)
    # 優先載入隨工具打包或專案內建的 PingFang 字體（相容 Windows / Linux）
    for _fp in (
        APP_DIR / "ventoy" / "PingFangTC-Regular.otf",
        APP_DIR.parent.parent / "configs" / "ventoy" / "PingFangTC-Regular.otf",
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

    backend = LauncherBackend(app)
    engine.rootContext().setContextProperty("launcherBackend", backend)

    qml_file = APP_DIR / "launcher.qml"
    engine.load(str(qml_file))
    if not engine.rootObjects():
        sys.exit(-1)

    sys.exit(app.exec())


if __name__ == "__main__":
    main()

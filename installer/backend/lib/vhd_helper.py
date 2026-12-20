#!/usr/bin/env python3
import json
import os
import struct
import sys
import uuid
from pathlib import Path

VHD_LOCALE_TEXT = {
    "zh_TW": {
        "prompt": "選擇一個項目來啟動",
        "timeout": "選擇的項目將在 %d 秒後啟動",
        "alias": "啟動 VelOS Portable",
        "iso_alias": "安裝/維護 VelOS",
        "arch_alias": "維護 Arch/VelOS",
    },
    "zh_CN": {
        "prompt": "选择一个项目来启动",
        "timeout": "选择的项目将在 %d 秒后启动",
        "alias": "启动 VelOS Portable",
        "iso_alias": "安装 VelOS",
        "arch_alias": "维护 Arch/VelOS",
    },
    "en_US": {
        "prompt": "Select an OS to boot",
        "timeout": "Selected item will boot in %d seconds",
        "alias": "Boot VelOS Portable",
        "iso_alias": "Install / Rescue VelOS",
        "arch_alias": "Arch/VelOS Rescue",
    },
    "ja_JP": {
        "prompt": "起動する OS を選択してください",
        "timeout": "%d 秒後に起動します",
        "alias": "VelOS Portable を起動",
        "iso_alias": "VelOS をインストール",
        "arch_alias": "Arch/VelOS メンテナンス",
    },
    "ko_KR": {
        "prompt": "부팅할 항목을 선택하세요",
        "timeout": "%d초 후 선택한 항목이 부팅됩니다",
        "alias": "VelOS Portable 시작",
        "iso_alias": "VelOS 설치",
        "arch_alias": "Arch/VelOS 복구",
    },
    "de_DE": {
        "prompt": "Betriebssystem zum Starten wählen",
        "timeout": "Ausgewählter Eintrag startet in %d Sekunden",
        "alias": "VelOS Portable starten",
        "iso_alias": "VelOS installieren",
        "arch_alias": "Arch/VelOS Wartung",
    },
    "fr_FR": {
        "prompt": "Sélectionnez un système à démarrer",
        "timeout": "Démarrage dans %d secondes",
        "alias": "Démarrer VelOS Portable",
        "iso_alias": "Installer VelOS",
        "arch_alias": "Maintenance Arch/VelOS",
    },
    "es_ES": {
        "prompt": "Seleccione un sistema para iniciar",
        "timeout": "Iniciando en %d segundos",
        "alias": "Iniciar VelOS Portable",
        "iso_alias": "Instalar VelOS",
        "arch_alias": "Mantenimiento Arch/VelOS",
    },
    "ru_RU": {
        "prompt": "Выберите систему для загрузки",
        "timeout": "Выбранный пункт запустится через %d сек.",
        "alias": "Запустить VelOS Portable",
        "iso_alias": "Установить VelOS",
        "arch_alias": "Восстановление Arch/VelOS",
    },
}


def _vhd_chs(total_sectors):
    if total_sectors > 65535 * 16 * 255:
        total_sectors = 65535 * 16 * 255
    if total_sectors >= 65535 * 16 * 63:
        spt = 255
        heads = 16
        cyl_times_heads = total_sectors // spt
    else:
        spt = 17
        cyl_times_heads = total_sectors // spt
        heads = (cyl_times_heads + 1023) // 1024
        if heads < 4:
            heads = 4
        if cyl_times_heads >= (heads * 1024) or heads > 16:
            spt = 31
            heads = 16
            cyl_times_heads = total_sectors // spt
        if cyl_times_heads >= (heads * 1024):
            spt = 63
            heads = 16
            cyl_times_heads = total_sectors // spt
    cyls = min(65535, cyl_times_heads // heads)
    return struct.pack(">HBB", cyls, heads, spt)


def create_fixed_vhd(path_str, size_gib):
    size_bytes = int(size_gib) * 1000 * 1000 * 1000
    total_sectors = size_bytes // 512

    footer = bytearray(512)
    footer[0:8] = b"conectix"                        # Cookie
    struct.pack_into(">I", footer, 8, 0x00000002)    # Features
    struct.pack_into(">I", footer, 12, 0x00010000)   # File Format Version 1.0
    struct.pack_into(">Q", footer, 16, 0xFFFFFFFFFFFFFFFF)  # Data Offset (Fixed disk)
    struct.pack_into(">I", footer, 24, 0)            # Timestamp
    footer[28:32] = b"vel "                          # Creator Application
    struct.pack_into(">I", footer, 32, 0x00010000)   # Creator Version
    footer[36:40] = b"Wi2k"                          # Creator Host OS
    struct.pack_into(">Q", footer, 40, size_bytes)   # Original Size
    struct.pack_into(">Q", footer, 48, size_bytes)   # Current Size
    footer[56:60] = _vhd_chs(total_sectors)          # Disk Geometry
    struct.pack_into(">I", footer, 60, 2)            # Disk Type = Fixed (2)
    footer[68:84] = uuid.uuid4().bytes               # Unique ID
    footer[84] = 0                                   # Saved State

    chk = (~sum(footer)) & 0xFFFFFFFF
    struct.pack_into(">I", footer, 64, chk)

    p = Path(path_str)
    p.parent.mkdir(parents=True, exist_ok=True)
    # exFAT 不支援稀疏檔案，必須實際寫入零區塊；以 10 MB 分塊寫入並即時回報進度，避免畫面看似卡死
    chunk_size = 10 * 1000 * 1000
    zero_chunk = b"\x00" * chunk_size
    total_chunks = size_bytes // chunk_size
    report_every = max(1, total_chunks // 40)

    with open(p, "wb") as f:
        for idx in range(total_chunks):
            f.write(zero_chunk)
            if (idx + 1) % report_every == 0 or (idx + 1) == total_chunks:
                done_gib = ((idx + 1) * chunk_size) / (1000 ** 3)
                pct = int(((idx + 1) * 100) / total_chunks)
                print(f"PROGRESS:7:正在建立 .vhd.vtoy 虛擬磁碟 ({done_gib:.1f} / {size_gib} GB, {pct}%)...", flush=True)
        rem = size_bytes % chunk_size
        if rem:
            f.write(b"\x00" * rem)
        f.write(footer)
        f.flush()
        os.fsync(f.fileno())


def setup_ventoy(ventoy_dir_str, vtoy_lang, image_rel_path, install_sys=True, copy_iso=False, iso_rel_path="/ventoy/Images/ISO/VelOS.iso", copy_arch=False, arch_rel_path="/ventoy/Images/ISO/archlinux.iso"):
    vdir = Path(ventoy_dir_str)
    vdir.mkdir(parents=True, exist_ok=True)

    texts = VHD_LOCALE_TEXT.get(vtoy_lang, VHD_LOCALE_TEXT["en_US"])
    json_path = vdir / "ventoy.json"
    if json_path.exists():
        try:
            cfg = json.loads(json_path.read_text(encoding="utf-8"))
        except Exception:
            cfg = {}
    else:
        cfg = {}

    controls = cfg.get("control", [])
    ctrl_map = {}
    for item in controls:
        if isinstance(item, dict):
            ctrl_map.update(item)
    ctrl_map.setdefault("VTOY_WIN11_BYPASS_CHECK", "0")
    ctrl_map.setdefault("VTOY_WIN11_BYPASS_NRO", "0")
    ctrl_map["VTOY_LINUX_REMOUNT"] = "1"
    ctrl_map.setdefault("VTOY_SECONDARY_BOOT_MENU", "0")
    ctrl_map["VTOY_MENU_LANGUAGE"] = vtoy_lang
    ctrl_map["VTOY_DEFAULT_SEARCH_ROOT"] = "/ventoy/Images"
    cfg["control"] = [{k: v} for k, v in ctrl_map.items()]

    cfg["theme"] = {
        "file": "/ventoy/vel_theme/theme.txt",
        "gfxmode": "max",
        "fonts": ["/ventoy/PingFangTC-Regular.otf"],
    }

    if install_sys or copy_iso or copy_arch:
        aliases = list(cfg.get("menu_alias", []))
        classes = list(cfg.get("menu_class", []))
        img_list = list(cfg.get("image_list", []))

        ordered_items = []
        if install_sys:
            ordered_items.append((image_rel_path, texts["alias"]))
        elif any(a.get("image") == image_rel_path for a in aliases):
            # 若原先已有 VelOS Portable 項目，確保其仍維持在 menu_alias 第一位
            existing_alias = next((a.get("alias") for a in aliases if a.get("image") == image_rel_path), texts["alias"])
            ordered_items.append((image_rel_path, existing_alias))
        if copy_iso:
            ordered_items.append((iso_rel_path, texts["iso_alias"]))
        if copy_arch:
            ordered_items.append((arch_rel_path, texts["arch_alias"]))

        def _norm_path(p):
            return "/" + str(p or "").replace("\\", "/").strip().lstrip("/").lower()

        def _norm_name(k):
            return Path(str(k or "").replace("\\", "/").strip()).name.lower()

        managed_rels_norm = {_norm_path(rel) for rel, _ in ordered_items}
        managed_names_norm = {_norm_name(Path(r).name) for r, _ in ordered_items}

        other_aliases = []
        seen_alias = set()
        for a in aliases:
            if not isinstance(a, dict):
                continue
            nk = _norm_path(a.get("image", ""))
            if nk in managed_rels_norm or nk in seen_alias:
                continue
            seen_alias.add(nk)
            other_aliases.append(a)

        other_classes = []
        seen_class = set()
        for c in classes:
            if not isinstance(c, dict):
                continue
            nk = _norm_name(c.get("key", ""))
            if nk in managed_names_norm or nk in seen_class:
                continue
            seen_class.add(nk)
            other_classes.append(c)

        other_imgs = []
        seen_imgs = set(managed_rels_norm)
        for x in img_list:
            nx = _norm_path(x)
            if nx in seen_imgs:
                continue
            seen_imgs.add(nx)
            other_imgs.append(x)

        cfg["menu_alias"] = [{"image": rel, "alias": al} for rel, al in ordered_items] + other_aliases
        cfg["menu_class"] = [
            {"key": Path(rel).name, "class": "archcraft" if "archlinux" in Path(rel).name.lower() else "velos"}
            for rel, _ in ordered_items
        ] + other_classes
        cfg["image_list"] = [rel for rel, _ in ordered_items] + other_imgs

    json_path.write_text(json.dumps(cfg, indent=4, ensure_ascii=False) + "\n", encoding="utf-8")

    theme_path = vdir / "vel_theme" / "theme.txt"
    if theme_path.exists():
        theme_txt = f"""# Main options
title-text: ""
desktop-image: "background.png"
desktop-color: "#000000"
terminal-font: "Terminus Regular 14"
terminal-box: "terminal_box_*.png"
terminal-left: "0"
terminal-top: "0"
terminal-width: "100%"
terminal-height: "100%"
terminal-border: "0"

# Prompt label (externalized from background.png)
+ label {{
    left = 15%
    top = 26%
    align = "left"
    text = "{texts['prompt']}"
    color = "#ffffff"
    font = "Ubuntu Regular 20"
}}

# Boot menu
+ boot_menu {{
    left = 15%
    top = 40%
    width = 55%
    height = 65%
    item_font = "Ubuntu Regular 20"
    item_color = "#cccccc"
    selected_item_color = "#ffffff"
    icon_width = 36
    icon_height = 36
    item_icon_space = 20
    item_height = 40
    item_padding = 2
    item_spacing = 10
    selected_item_pixmap_style = "select_*.png"
}}

# Countdown label
+ label {{
    left = 15%
    top = 31%
    align = "center"
    id = "__timeout__"
    text = "{texts['timeout']}"
    color = "#cccccc"
    font = "Ubuntu Regular 17"
}}

+ hbox {{
    left = 30%
    top = 95%
    width = 10%
    height = 25
    + label {{ text = "@VTOY_HOTKEY_TIP@" color = "white" align = "left" }}
}}

+ hbox {{
    left = 90%
    top = 5
    width = 10%
    height = 25
    + label {{ text = "@VTOY_MEM_DISK@" color = "white" align = "left" }}
}}
"""
        theme_path.write_text(theme_txt, encoding="utf-8")


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "create-vhd":
        create_fixed_vhd(sys.argv[2], int(sys.argv[3]))
    elif cmd == "setup-ventoy":
        inst_sys = (sys.argv[5].lower() == "true") if len(sys.argv) > 5 else True
        copy_iso = (sys.argv[6].lower() == "true") if len(sys.argv) > 6 else False
        iso_rel = sys.argv[7] if len(sys.argv) > 7 else "/ventoy/Images/ISO/VelOS.iso"
        copy_arch = (sys.argv[8].lower() == "true") if len(sys.argv) > 8 else False
        arch_rel = sys.argv[9] if len(sys.argv) > 9 else "/ventoy/Images/ISO/archlinux.iso"
        setup_ventoy(sys.argv[2], sys.argv[3], sys.argv[4], inst_sys, copy_iso, iso_rel, copy_arch, arch_rel)
    else:
        raise SystemExit(f"Unknown command: {cmd}")

#!/usr/bin/env bash
set -euo pipefail

# Expected env from 07-optional.sh:
# OPT_COMP_DIR, TARGET_MOUNT, TARGET_USER, INSTALL_MODE

WALL_SRC="$OPT_COMP_DIR/assets/Wallpapers"
if [[ ! -d "$WALL_SRC" ]]; then
    echo "[警告] 找不到桌布資源目錄：$WALL_SRC" >&2
    exit 0
fi

# 1. 部署至 /etc/skel（供 OEM OOBE 及日後新建使用者自動繼承）
mkdir -p "$TARGET_MOUNT/etc/skel/Pictures/Wallpapers"
rsync -a "$WALL_SRC/" "$TARGET_MOUNT/etc/skel/Pictures/Wallpapers/"
for sfile in \
    "$TARGET_MOUNT/etc/skel/.local/state/session.json" \
    "$TARGET_MOUNT/etc/skel/.local/state/DankMaterialShell/session.json" \
    "$TARGET_MOUNT/etc/skel/.local/state/dms/session.json"; do
    if [[ -f "$sfile" ]]; then
        jq --arg wp "/home/__VELOS_USER__/Pictures/Wallpapers" \
           --arg def "/usr/share/backgrounds/velos/default.jpg" \
           '(if has("wallpaperPath") then .wallpaperPath = $def else . end) |
            (if has("wallpaperPathLight") then .wallpaperPathLight = $def else . end) |
            (if has("wallpaperPathDark") then .wallpaperPathDark = $def else . end) |
            (if has("wallpaperFolders") then .wallpaperFolders = [{"path": $wp, "recursive": true}] else . end)' \
           "$sfile" > "${sfile}.tmp" && mv "${sfile}.tmp" "$sfile"
    fi
done

# 2. 若非 OEM 模式，同步部署至當前安裝使用者家目錄
if [[ "$INSTALL_MODE" != "oem" && -n "${TARGET_USER:-}" ]]; then
    USER_HOME="$TARGET_MOUNT/home/$TARGET_USER"
    mkdir -p "$USER_HOME/Pictures/Wallpapers"
    rsync -a "$WALL_SRC/" "$USER_HOME/Pictures/Wallpapers/"
    for sfile in \
        "$USER_HOME/.local/state/session.json" \
        "$USER_HOME/.local/state/DankMaterialShell/session.json" \
        "$USER_HOME/.local/state/dms/session.json"; do
        if [[ -f "$sfile" ]]; then
            jq --arg wp "/home/${TARGET_USER}/Pictures/Wallpapers" \
               --arg def "/usr/share/backgrounds/velos/default.jpg" \
               '(if has("wallpaperPath") then .wallpaperPath = $def else . end) |
                (if has("wallpaperPathLight") then .wallpaperPathLight = $def else . end) |
                (if has("wallpaperPathDark") then .wallpaperPathDark = $def else . end) |
                (if has("wallpaperFolders") then .wallpaperFolders = [{"path": $wp, "recursive": true}] else . end)' \
               "$sfile" > "${sfile}.tmp" && mv "${sfile}.tmp" "$sfile"
        fi
    done
    arch-chroot "$TARGET_MOUNT" chown -R "${TARGET_USER}:${TARGET_USER}" "/home/${TARGET_USER}/Pictures/Wallpapers"
fi

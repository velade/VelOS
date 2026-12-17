#!/usr/bin/env bash
set -euo pipefail

INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")
USERNAME=$(jq -r '.username // ""' "$CONFIG_FILE")
USER_HOME="$TARGET_MOUNT/home/$USERNAME"

report_progress 75 "正在套用使用者預設目錄、擴展與亮色主題..."

USER_DIRS=(Desktop Documents Downloads Music Pictures Public Templates Videos Projects Temp Applications/ManagedAppimages)
for d in "${USER_DIRS[@]}"; do
    mkdir -p "$TARGET_MOUNT/etc/skel/$d"
    [[ "$INSTALL_MODE" != "oem" ]] && mkdir -p "$USER_HOME/$d"
done

CONFIGS_DIR="${VELOS_CONFIGS_DIR:-$REPO_ROOT/configs}"
ASSETS_DIR="${VELOS_ASSETS_DIR:-$REPO_ROOT/optional-assets}"

if [[ -d "$CONFIGS_DIR/user" ]]; then
    rsync -a "$CONFIGS_DIR/user/" "$TARGET_MOUNT/etc/skel/"

    # 將模板內任何非目標固定路徑的軟連結泛化為 __VELOS_USER__（供日後新建使用者或 OEM OOBE 展開）
    python3 - "$TARGET_MOUNT/etc/skel" "__VELOS_USER__" << 'PYEOF'
import os, re, sys
from pathlib import Path

base_path = Path(sys.argv[1])
target_user = sys.argv[2]

for root_dir, dirs, files in os.walk(base_path):
    for name in dirs + files:
        p = Path(root_dir) / name
        if p.is_symlink():
            tgt = os.readlink(p)
            new_tgt = re.sub(r"^/home/[^/]+(/Projects/VelOS_ISO/configs/user)?", f"/home/{target_user}", tgt)
            new_tgt = new_tgt.replace("__VELOS_USER__", target_user)
            if new_tgt != tgt:
                p.unlink()
                p.symlink_to(new_tgt)
PYEOF

    if [[ "$INSTALL_MODE" != "oem" ]]; then
        rsync -a "$CONFIGS_DIR/user/" "$USER_HOME/"

        # 將模板佔位符 __VELOS_USER__ 與任何殘留的非目標家目錄路徑統一替換為當前安裝使用者
        find "$USER_HOME" -type f \( -name "*.conf" -o -name "*.json" -o -name "*.jsonc" -o -name "*.kdl" -o -name "*.toml" -o -name "*.zsh*" -o -name "*.ini" -o -name "*.sh" -o -name "*.qml" -o -name "*.desktop" -o -name "*.theme" -o -name "keyfile" \) \
            -exec sed -i -E "s|__VELOS_USER__|${USERNAME}|g; s|/home/[^/]+/|/home/${USERNAME}/|g" {} + 2>/dev/null || true

        python3 - "$USER_HOME" "$USERNAME" << 'PYEOF'
import os, re, sys
from pathlib import Path

base_path = Path(sys.argv[1])
target_user = sys.argv[2]

for root_dir, dirs, files in os.walk(base_path):
    for name in dirs + files:
        p = Path(root_dir) / name
        if p.is_symlink():
            tgt = os.readlink(p)
            new_tgt = re.sub(r"^/home/[^/]+(/Projects/VelOS_ISO/configs/user)?", f"/home/{target_user}", tgt)
            new_tgt = new_tgt.replace("__VELOS_USER__", target_user)
            if new_tgt != tgt:
                p.unlink()
                p.symlink_to(new_tgt)
PYEOF
    fi
fi

# 部署可選預裝桌布包；OEM 模式寫入 /etc/skel 並以 __VELOS_USER__ 佔位，OOBE 建帳號後自動展開
INSTALL_WALLPAPERS=$(jq -r '.install_wallpapers // true' "$CONFIG_FILE")
if [[ "$INSTALL_WALLPAPERS" == "true" && -d "$ASSETS_DIR/Wallpapers" ]]; then
    if [[ "$INSTALL_MODE" == "oem" ]]; then
        mkdir -p "$TARGET_MOUNT/etc/skel/Pictures/Wallpapers"
        rsync -a "$ASSETS_DIR/Wallpapers/" "$TARGET_MOUNT/etc/skel/Pictures/Wallpapers/"
        for sfile in "$TARGET_MOUNT/etc/skel/.local/state/session.json" "$TARGET_MOUNT/etc/skel/.local/state/DankMaterialShell/session.json" "$TARGET_MOUNT/etc/skel/.local/state/dms/session.json"; do
            if [[ -f "$sfile" ]]; then
                jq --arg wp "/home/__VELOS_USER__/Pictures/Wallpapers" \
                   'if has("wallpaperFolders") then .wallpaperFolders = [{"path": $wp, "recursive": true}] else . end' \
                   "$sfile" > "${sfile}.tmp" && mv "${sfile}.tmp" "$sfile"
            fi
        done
    else
        mkdir -p "$USER_HOME/Pictures/Wallpapers"
        rsync -a "$ASSETS_DIR/Wallpapers/" "$USER_HOME/Pictures/Wallpapers/"
        for sfile in "$USER_HOME/.local/state/session.json" "$USER_HOME/.local/state/DankMaterialShell/session.json" "$USER_HOME/.local/state/dms/session.json"; do
            if [[ -f "$sfile" ]]; then
                jq --arg wp "/home/${USERNAME}/Pictures/Wallpapers" \
                   'if has("wallpaperFolders") then .wallpaperFolders = [{"path": $wp, "recursive": true}] else . end' \
                   "$sfile" > "${sfile}.tmp" && mv "${sfile}.tmp" "$sfile"
            fi
        done
    fi
fi

if [[ "$INSTALL_MODE" != "oem" ]]; then
    touch "$USER_HOME/.velos-initialized"
    arch-chroot "$TARGET_MOUNT" chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}"
fi

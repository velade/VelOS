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

        # 依目標使用者家目錄路徑動態計算 Gear Lever TwinDesk app ID（md5("/home/<user>/Applications/ManagedAppimages/twindesk.appimage")）
        GL_CONF="$USER_HOME/.var/app/it.mijorus.gearlever/config/gearlever.conf"
        if [[ -f "$GL_CONF" ]]; then
            TD_APP_ID=$(printf '%s' "/home/${USERNAME}/Applications/ManagedAppimages/twindesk.appimage" | md5sum | awk '{print $1}')
            sed -i "s|__TWINDESK_APP_ID__|${TD_APP_ID}|g" "$GL_CONF"
        fi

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

if [[ "$INSTALL_MODE" != "oem" ]]; then
    touch "$USER_HOME/.velos-initialized"
    arch-chroot "$TARGET_MOUNT" chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}"
fi

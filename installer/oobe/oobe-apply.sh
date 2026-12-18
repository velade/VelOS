#!/usr/bin/env bash
set -euo pipefail

CFG_FILE="${1:-/tmp/velos-oobe.json}"
TIMEZONE=$(jq -r '.timezone // "Asia/Taipei"' "$CFG_FILE")
LOCALE=$(jq -r '.locale // "zh_TW.UTF-8"' "$CFG_FILE")
HOSTNAME=$(jq -r '.hostname // "velos"' "$CFG_FILE")
USERNAME=$(jq -r '.username' "$CFG_FILE")
PASSWORD=$(jq -r '.password' "$CFG_FILE")

# 1. 時區、語系與主機名稱
ln -sf "/usr/share/zoneinfo/${TIMEZONE}" /etc/localtime
hwclock --systohc || true

sed -i "s/^#${LOCALE}/${LOCALE}/" /etc/locale.gen
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen
locale-gen
echo "LANG=${LOCALE}" > /etc/locale.conf
echo "$HOSTNAME" > /etc/hostname

# 2. 建立使用者並設定密碼
DISPLAY_NAME=$(jq -r '.display_name // ""' "$CONFIG_FILE" | tr -d ':\n\r')
if ! id "$USERNAME" >/dev/null 2>&1; then
    if [[ -n "$DISPLAY_NAME" ]]; then
        useradd -m -G wheel,video,audio,input,storage -s /usr/bin/zsh -c "$DISPLAY_NAME" "$USERNAME"
    else
        useradd -m -G wheel,video,audio,input,storage -s /usr/bin/zsh "$USERNAME"
    fi
fi
PASS_HASH=$(openssl passwd -6 "$PASSWORD")
usermod -p "$PASS_HASH" "$USERNAME"
usermod -p "$PASS_HASH" root
passwd -u "$USERNAME" 2>/dev/null || true

# 3. 展開家目錄模板與初始化設定（直接以 --user 模式執行，避免 su 登入 shell 靜默失敗）
USER_HOME="/home/${USERNAME}"
if [[ -x /usr/local/bin/velos-user-init ]]; then
    /usr/local/bin/velos-user-init --user "$USERNAME"
fi
chown -R "${USERNAME}:${USERNAME}" "$USER_HOME"

# 4. 配置 dms-greeter 路徑與 ACL 權限
if id "greeter" >/dev/null 2>&1 && [[ -d /var/cache/dms-greeter ]]; then
    python3 - /var/cache/dms-greeter "$USERNAME" << 'PYEOF'
import os, re, sys
from pathlib import Path

greeter_dir = Path(sys.argv[1])
username = sys.argv[2]

for root_dir, dirs, files in os.walk(greeter_dir):
    for name in dirs + files:
        p = Path(root_dir) / name
        if p.is_symlink():
            tgt = os.readlink(p)
            new_tgt = re.sub(r"^/home/[^/]+", f"/home/{username}", tgt).replace("__VELOS_USER__", username)
            if new_tgt != tgt:
                p.unlink()
                p.symlink_to(new_tgt)
PYEOF
    find /var/cache/dms-greeter -type f -exec sed -i -E \
        -e "s|/home/[^/]+/|/home/${USERNAME}/|g" \
        -e "s|__VELOS_USER__|${USERNAME}|g" \
        {} + 2>/dev/null || true
    usermod -aG greeter "$USERNAME"
    chown -R greeter:greeter /var/cache/dms-greeter
    chmod 750 /var/cache/dms-greeter
    setfacl -m "u:greeter:x" "$USER_HOME" 2>/dev/null || true
    for sub in .config .config/dms .local .local/state .local/state/dms .cache .cache/dms; do
        [[ -d "${USER_HOME}/${sub}" ]] && setfacl -R -m "u:greeter:rx" "${USER_HOME}/${sub}" 2>/dev/null || true
    done
fi

# 5. 還原正常 greetd 登入設定並清理暫存
if [[ -f /etc/greetd/config.toml.velos-normal ]]; then
    mv -f /etc/greetd/config.toml.velos-normal /etc/greetd/config.toml
fi
rm -f "$CFG_FILE"

#!/usr/bin/env bash
set -euo pipefail

INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")
USERNAME=$(jq -r '.username // ""' "$CONFIG_FILE")
PASSWORD=$(jq -r '.password // ""' "$CONFIG_FILE")

BUILD_USER="$USERNAME"
if [[ "$INSTALL_MODE" == "oem" ]]; then
    BUILD_USER="_velos_oem"
fi

cleanup_installer_tmp() {
    rm -rf "$TARGET_MOUNT/var/tmp/velos-sudo.sh" "$TARGET_MOUNT/var/tmp/velos-askpass.sh" "$TARGET_MOUNT/var/tmp/yay-bin" "$TARGET_MOUNT/var/tmp/vtoyboot-run" "$TARGET_MOUNT/etc/sudoers.d/velos-oem-build"
    if [[ "$INSTALL_MODE" == "oem" ]] && arch-chroot "$TARGET_MOUNT" id "_velos_oem" >/dev/null 2>&1; then
        arch-chroot "$TARGET_MOUNT" userdel -rf "_velos_oem" 2>/dev/null || true
    fi
    if grep -q "\[velos-local\]" "$TARGET_MOUNT/etc/pacman.conf" 2>/dev/null; then
        sed -i '/\[velos-local\]/,+2d' "$TARGET_MOUNT/etc/pacman.conf"
        rm -rf "$TARGET_MOUNT/opt/velos-local-repo"
    fi
}
trap cleanup_installer_tmp EXIT

if [[ -d "$REPO_ROOT/local-repo" ]] && ls "$REPO_ROOT/local-repo/"*.pkg.tar.zst >/dev/null 2>&1; then
    report_progress 80 "偵測到測試用本地倉庫，正在設定高速本地安裝源..."
    mkdir -p "$TARGET_MOUNT/opt/velos-local-repo"
    cp "$REPO_ROOT/local-repo/"* "$TARGET_MOUNT/opt/velos-local-repo/"
    cat << 'REPOEOF' >> "$TARGET_MOUNT/etc/pacman.conf"

[velos-local]
SigLevel = Optional TrustAll
Server = file:///opt/velos-local-repo
REPOEOF
    retry_cmd arch-chroot "$TARGET_MOUNT" pacman -Sy
fi

if [[ "$INSTALL_MODE" == "oem" ]]; then
    arch-chroot "$TARGET_MOUNT" useradd -m -s /bin/bash "$BUILD_USER"
    echo "${BUILD_USER} ALL=(ALL:ALL) NOPASSWD: ALL" > "$TARGET_MOUNT/etc/sudoers.d/velos-oem-build"
    chmod 440 "$TARGET_MOUNT/etc/sudoers.d/velos-oem-build"
    cat << 'ASKEOF' > "$TARGET_MOUNT/var/tmp/velos-askpass.sh"
#!/usr/bin/env bash
true
ASKEOF
    cat << 'SUDOEOF' > "$TARGET_MOUNT/var/tmp/velos-sudo.sh"
#!/usr/bin/env bash
/usr/bin/sudo "$@"
SUDOEOF
else
    # 建立臨時免互動密碼餵入腳本（安裝結束後由 trap 自動徹底清除）
    cat << ASKEOF > "$TARGET_MOUNT/var/tmp/velos-askpass.sh"
#!/usr/bin/env bash
printf '%s\n' '${PASSWORD}'
ASKEOF

    cat << SUDOEOF > "$TARGET_MOUNT/var/tmp/velos-sudo.sh"
#!/usr/bin/env bash
printf '%s\n' '${PASSWORD}' | /usr/bin/sudo -S -p '' "\$@"
SUDOEOF
fi

chmod 755 "$TARGET_MOUNT/var/tmp/velos-askpass.sh" "$TARGET_MOUNT/var/tmp/velos-sudo.sh"

report_progress 83 "正在配置 AUR 套件管理器 (yay)..."

if arch-chroot "$TARGET_MOUNT" pacman -Si "velos-local/yay-bin" >/dev/null 2>&1; then
    retry_cmd arch-chroot "$TARGET_MOUNT" pacman -S --noconfirm --needed "velos-local/yay-bin"
elif arch-chroot "$TARGET_MOUNT" pacman -Si "velos-local/yay" >/dev/null 2>&1; then
    retry_cmd arch-chroot "$TARGET_MOUNT" pacman -S --noconfirm --needed "velos-local/yay"
else
    retry_cmd arch-chroot "$TARGET_MOUNT" su - "$BUILD_USER" -c "
        rm -rf /var/tmp/yay-bin && \
        git clone --depth=1 https://aur.archlinux.org/yay-bin.git /var/tmp/yay-bin && \
        cd /var/tmp/yay-bin && \
        makepkg -s --noconfirm
    " < /dev/null
    arch-chroot "$TARGET_MOUNT" bash -c 'pacman -U --noconfirm /var/tmp/yay-bin/*.pkg.tar.zst'
    rm -rf "$TARGET_MOUNT/var/tmp/yay-bin"
fi

report_progress 87 "正在安裝 Dux Shell、Chrome、Pamac 與專屬字體..."
PACKAGES_DIR="${VELOS_PACKAGES_DIR:-$REPO_ROOT/packages}"
if [[ ! -d "$PACKAGES_DIR/core" ]]; then
    PACKAGES_DIR="$REPO_ROOT/packages"
fi

AUR_PKGS=()
while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" =~ ^# ]] && continue
    AUR_PKGS+=("$line")
done < "$PACKAGES_DIR/core/aur.txt"

if [[ ${#AUR_PKGS[@]} -gt 0 ]]; then
    AUR_OK="false"
    if [[ ! -f "$REPO_ROOT/OFFLINE_MODE" || "${VELOS_HAS_NETWORK:-false}" == "true" ]]; then
        if [[ -f "$REPO_ROOT/OFFLINE_MODE" ]]; then
            if arch-chroot "$TARGET_MOUNT" su - "$BUILD_USER" -c "
                export SUDO_ASKPASS=/var/tmp/velos-askpass.sh
                yay --sudo /var/tmp/velos-sudo.sh --save && \
                yay -S --noconfirm --needed --answerdiff None --answerclean None --answeredit None --answerupgrade None --batchinstall ${AUR_PKGS[*]} && \
                yay --sudo /usr/bin/sudo --save
            " < /dev/null; then
                AUR_OK="true"
            else
                echo "[回落] 線上安裝 AUR 失敗，改用 ISO 內建本地倉庫..." >&2
            fi
        else
            retry_cmd arch-chroot "$TARGET_MOUNT" su - "$BUILD_USER" -c "
                export SUDO_ASKPASS=/var/tmp/velos-askpass.sh
                yay --sudo /var/tmp/velos-sudo.sh --save && \
                yay -S --noconfirm --needed --answerdiff None --answerclean None --answeredit None --answerupgrade None --batchinstall ${AUR_PKGS[*]} && \
                yay --sudo /usr/bin/sudo --save
            " < /dev/null
            AUR_OK="true"
        fi
    fi
    if [[ "$AUR_OK" != "true" && -f "$REPO_ROOT/OFFLINE_MODE" && -d "$TARGET_MOUNT/opt/velos-local-repo" ]]; then
        arch-chroot "$TARGET_MOUNT" pacman -S --noconfirm --needed "${AUR_PKGS[@]}"
    fi
fi

if [[ "$INSTALL_MODE" == "oem" ]]; then
    rm -f "$TARGET_MOUNT/etc/sudoers.d/velos-oem-build"
    arch-chroot "$TARGET_MOUNT" userdel -rf "$BUILD_USER" 2>/dev/null || true
fi


# 設定 Flathub 倉庫並系統級安裝 Gear Lever
if [[ -x "$TARGET_MOUNT/usr/bin/flatpak" ]]; then
    report_progress 92 "正在安裝 Flatpak 應用 (Gear Lever)..."
    retry_cmd arch-chroot "$TARGET_MOUNT" dbus-run-session flatpak remote-add --system --if-not-exists flathub "https://dl.flathub.org/repo/flathub.flatpakrepo"
    if curl -fsSL --connect-timeout 3 --max-time 5 "https://mirrors.ustc.edu.cn/flathub/config" >/dev/null 2>&1; then
        arch-chroot "$TARGET_MOUNT" dbus-run-session flatpak remote-modify --system flathub --url="https://mirrors.ustc.edu.cn/flathub/" 2>/dev/null || true
    fi
    if ! retry_cmd arch-chroot "$TARGET_MOUNT" dbus-run-session flatpak install --system --noninteractive -y flathub it.mijorus.gearlever; then
        echo "[重試] 切換回官方 Flathub 源重試安裝 Gear Lever..."
        arch-chroot "$TARGET_MOUNT" dbus-run-session flatpak remote-modify --system flathub --url="https://dl.flathub.org/repo/"
        retry_cmd arch-chroot "$TARGET_MOUNT" dbus-run-session flatpak install --system --noninteractive -y flathub it.mijorus.gearlever || echo "[警告] Gear Lever 安裝失敗，請於進入系統後再手動安裝"
    fi
    arch-chroot "$TARGET_MOUNT" dbus-run-session flatpak remote-modify --system flathub --url="https://dl.flathub.org/repo/" 2>/dev/null || true
fi

# 透過 Gear Lever 管理方式下載最新 TwinDesk FullKVM AppImage（取代 AUR twindesk-fullkvm-bin）
report_progress 93 "正在下載最新版 TwinDesk AppImage..."
TD_API_URL="https://api.github.com/repos/InukaAsith/TwinDesk/releases/latest"
TD_DIRECT_URL=$(curl -fsSL --connect-timeout 15 --max-time 25 -H "User-Agent: VelOS-Installer" "$TD_API_URL" 2>/dev/null \
    | jq -r '.assets[]? | select(.name | test("^TwinDesk-FullKVM-.*-x86_64\\.AppImage$")) | .browser_download_url' \
    | head -n1 || true)
if [[ -n "$TD_DIRECT_URL" ]]; then
    SKEL_AI_DIR="$TARGET_MOUNT/etc/skel/Applications/ManagedAppimages"
    mkdir -p "$SKEL_AI_DIR"
    TD_TARGET="$SKEL_AI_DIR/twindesk.appimage"
    TD_MIRROR_URL="$TD_DIRECT_URL"
    if [[ -n "${GITHUB_MIRROR:-}" ]]; then
        TD_MIRROR_URL="${GITHUB_MIRROR%/}/${TD_DIRECT_URL}"
    fi
    td_ok="false"
    for td_u in "$TD_MIRROR_URL" "$TD_DIRECT_URL"; do
        if curl -fL --connect-timeout 15 --speed-time 25 --speed-limit 1024 "$td_u" -o "$TD_TARGET"; then
            td_ok="true"
            break
        fi
    done
    if [[ "$td_ok" == "true" ]]; then
        chmod 755 "$TD_TARGET"
        if [[ "$INSTALL_MODE" != "oem" && -n "${USERNAME:-}" && -d "$TARGET_MOUNT/home/${USERNAME}" ]]; then
            USER_AI_DIR="$TARGET_MOUNT/home/${USERNAME}/Applications/ManagedAppimages"
            mkdir -p "$USER_AI_DIR"
            cp -a "$TD_TARGET" "$USER_AI_DIR/twindesk.appimage"
            arch-chroot "$TARGET_MOUNT" chown "${USERNAME}:${USERNAME}" "/home/${USERNAME}/Applications/ManagedAppimages/twindesk.appimage" 2>/dev/null || true
        fi
    else
        rm -f "$TD_TARGET"
        echo "[警告] TwinDesk AppImage 下載失敗，請進入系統後自行以 Gear Lever 安裝。"
    fi
else
    echo "[警告] 無法取得 TwinDesk 最新 Release 資訊，請進入系統後自行以 Gear Lever 安裝。"
fi

# 提供 twindesk 指令包裝腳本，相容 VelLoader 預設啟動項
cat > "$TARGET_MOUNT/usr/local/bin/twindesk" << 'EOF'
#!/usr/bin/env bash
APP="$HOME/Applications/ManagedAppimages/twindesk.appimage"
if [[ -x "$APP" ]]; then
    exec env DESKTOPINTEGRATION=1 "$APP" --no-sandbox "$@"
fi
exit 0
EOF
chmod 755 "$TARGET_MOUNT/usr/local/bin/twindesk"

# 舊架構 NVIDIA 顯卡（Maxwell/Pascal/Volta -> 580xx，Kepler -> 470xx）自動安裝對應 AUR 專版驅動；若失敗則退回開源 nouveau
if [[ "$INSTALL_MODE" != "usb_ventoy" && "$INSTALL_MODE" != "vtoy_image" ]]; then
    source "$INSTALLER_DIR/backend/lib/hardware.sh"
    NV_DRV=$(detect_nvidia_driver)
    if [[ "$NV_DRV" == "nvidia-580xx" || "$NV_DRV" == "nvidia-470xx" ]]; then
        report_progress 93 "偵測到舊架構 NVIDIA 顯卡，正在安裝 ${NV_DRV}-dkms..."
        if ! retry_cmd arch-chroot "$TARGET_MOUNT" su - "$BUILD_USER" -c "SUDO_ASKPASS=/var/tmp/velos-askpass.sh yay -S --noconfirm --needed --answerdiff None --answerclean None --answeredit None --answerupgrade None --batchinstall --sudoloop --sudo /var/tmp/velos-sudo.sh ${NV_DRV}-dkms ${NV_DRV}-utils" < /dev/null; then
            echo "[警告] ${NV_DRV}-dkms 安裝失敗，將自動切換為開源 Nouveau/Mesa 驅動。"
            sed -i -E 's/\bnvidia(_modeset|_uvm|_drm)?\b//g' "$TARGET_MOUNT/etc/mkinitcpio.conf"
        fi
    fi
fi

report_progress 95 "正在啟用系統級與使用者級背景服務..."

SYS_SERVICES=(
    "NetworkManager.service"
    "bluetooth.service"
    "greetd.service"
    "acpid.service"
    "avahi-daemon.service"
    "systemd-timesyncd.service"
    "tuned.service"
    "tuned-ppd.service"
    "linux-trackpad-driver.service"
    "velos-gpu-detect.service"
    "fstrim.timer"
)
for srv in "${SYS_SERVICES[@]}"; do
    arch-chroot "$TARGET_MOUNT" systemctl enable "$srv" || echo "[警告] 無法啟用服務: $srv"
done

USER_SERVICES=(
    "velos-user-init.service"
    "velos-first-login.service"
    "dms.service"
    "dfiles.service"
    "dmail.service"
    "dsearch.service"
    "ydotool.service"
    "wireplumber.service"
    "pipewire.socket"
    "pipewire-pulse.socket"
    "gcr-ssh-agent.socket"
    "gnome-keyring-daemon.socket"
)
for usrv in "${USER_SERVICES[@]}"; do
    arch-chroot "$TARGET_MOUNT" systemctl --global enable "$usrv" 2>/dev/null || true
done

# greetd 已直接套用 configs/system/etc/greetd/ 完整配置


# 載入 Gear Lever dconf 預設（非 OEM 模式）
if [[ "$INSTALL_MODE" != "oem" && -f "$TARGET_MOUNT/home/${USERNAME}/.config/velos-dconf/gearlever.ini" ]]; then
    arch-chroot "$TARGET_MOUNT" su - "$USERNAME" -c "
        dbus-run-session dconf load /it/mijorus/gearlever/ < ~/.config/velos-dconf/gearlever.ini
    " 2>/dev/null || true
fi

# 同步 dms-greeter 快取目錄並修正路徑與權限（此時 greetd 已安裝，greeter 用戶已存在）
if arch-chroot "$TARGET_MOUNT" id "greeter" >/dev/null 2>&1; then
    mkdir -p "$TARGET_MOUNT/var/cache/dms-greeter"
    CONFIGS_DIR="${VELOS_CONFIGS_DIR:-$REPO_ROOT/configs}"
    if [[ -d "$CONFIGS_DIR/system/var/cache/dms-greeter" ]]; then
        rsync -a --delete --exclude='.cache/' --exclude='users/' "$CONFIGS_DIR/system/var/cache/dms-greeter/" "$TARGET_MOUNT/var/cache/dms-greeter/"
    fi
    if [[ "$INSTALL_MODE" != "oem" ]]; then
        # 強制重建 /var/cache/dms-greeter 內所有指向 /home/* 或 __VELOS_USER__ 的軟連結
        python3 - "$TARGET_MOUNT/var/cache/dms-greeter" "$USERNAME" << 'PYEOF'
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
        find "$TARGET_MOUNT/var/cache/dms-greeter" -type f -exec sed -i -E \
            -e "s|/home/[^/]+/|/home/${USERNAME}/|g" \
            -e "s|__VELOS_USER__|${USERNAME}|g" \
            {} + 2>/dev/null || true
        # 將使用者加入 greeter 群組，使其無需 sudo 即可讀取 /var/cache/dms-greeter (750) 並顯示 Linked
        arch-chroot "$TARGET_MOUNT" usermod -aG greeter "$USERNAME"
        # 透過 ACL 授權 greeter 用戶穿透家目錄讀取主題、配色與桌布設定
        arch-chroot "$TARGET_MOUNT" setfacl -m u:greeter:x "/home/${USERNAME}" 2>/dev/null || true
        for sub in .config .config/dms .local .local/state .local/state/dms .cache .cache/dms; do
            if [[ -d "$TARGET_MOUNT/home/${USERNAME}/$sub" ]]; then
                arch-chroot "$TARGET_MOUNT" setfacl -R -m u:greeter:rx "/home/${USERNAME}/$sub" 2>/dev/null || true
            fi
        done
    fi
    arch-chroot "$TARGET_MOUNT" chown -R greeter:greeter /var/cache/dms-greeter
    arch-chroot "$TARGET_MOUNT" chmod 750 /var/cache/dms-greeter
fi

# OEM 模式：部署首次開機 OOBE 精靈並設定 greetd 首次開機自動進入 OOBE
if [[ "$INSTALL_MODE" == "oem" && -d "$INSTALLER_DIR/oobe" ]]; then
    report_progress 97 "正在配置 OEM 首次開機設定精靈 (OOBE)..."
    mkdir -p "$TARGET_MOUNT/opt/velos-oobe/qml"
    cp -r "$INSTALLER_DIR/oobe/"* "$TARGET_MOUNT/opt/velos-oobe/"
    for sub in theme components i18n assets; do
        [[ -d "$INSTALLER_DIR/qml/$sub" ]] && cp -r "$INSTALLER_DIR/qml/$sub" "$TARGET_MOUNT/opt/velos-oobe/qml/"
    done
    chmod +x "$TARGET_MOUNT/opt/velos-oobe/oobe.py" "$TARGET_MOUNT/opt/velos-oobe/oobe-apply.sh"
    if [[ -f "$TARGET_MOUNT/etc/greetd/config.toml" ]]; then
        cp -f "$TARGET_MOUNT/etc/greetd/config.toml" "$TARGET_MOUNT/etc/greetd/config.toml.velos-normal"
    fi
    cat << 'OOBEEOF' > "$TARGET_MOUNT/etc/greetd/config.toml"
[terminal]
vt = 1

[default_session]
user = "root"
command = "/usr/bin/env WLR_NO_HARDWARE_CURSORS=1 XCURSOR_THEME=Bibata-Material-Deep-Blue XCURSOR_SIZE=24 /usr/bin/cage -s -- /usr/bin/python3 /opt/velos-oobe/oobe.py"
OOBEEOF
fi

# Portable 模式（usb_ventoy / vtoy_image）：下載最新版 vtoyboot、保留至 ~/Applications/System/ 並於 chroot 內執行
if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
    # 預先寫入 nvidia-open 離線驅動快取，供跨機無網路切換使用
    mkdir -p "$TARGET_MOUNT/var/lib/velos/nvidia-cache/nvidia-open"
    cp -f "$TARGET_MOUNT"/var/cache/pacman/pkg/nvidia-open-dkms-*.pkg.tar.zst "$TARGET_MOUNT/var/lib/velos/nvidia-cache/nvidia-open/" 2>/dev/null || true
    cp -f "$TARGET_MOUNT"/var/cache/pacman/pkg/nvidia-utils-*.pkg.tar.zst "$TARGET_MOUNT/var/lib/velos/nvidia-cache/nvidia-open/" 2>/dev/null || true

    report_progress 98 "正在部署 vtoyboot-enhanced 並保留至 ~/Applications/System/..."
    VTOYBOOT_URL=$(fetch_github_release_url "velade/vtoyboot-enhanced" "\\.tar\\.gz$" || true)
    if [[ -n "$VTOYBOOT_URL" && "$VTOYBOOT_URL" != "null" ]]; then
        VTOYBOOT_TMP="/tmp/velos-vtoyboot"
        rm -rf "$VTOYBOOT_TMP" && mkdir -p "$VTOYBOOT_TMP"
        retry_cmd curl -fL --connect-timeout 15 --speed-time 30 --speed-limit 1024 "$VTOYBOOT_URL" -o "$VTOYBOOT_TMP/vtoyboot.tar.gz"
        tar -xzf "$VTOYBOOT_TMP/vtoyboot.tar.gz" -C "$VTOYBOOT_TMP"
        VTOYBOOT_SRC=$(find "$VTOYBOOT_TMP" -maxdepth 2 -type f -name "vtoyboot.sh" -printf '%h\n' | head -n1)
        if [[ -n "$VTOYBOOT_SRC" && -d "$VTOYBOOT_SRC" ]]; then
            VTOYBOOT_NAME=$(basename "$VTOYBOOT_SRC")
            mkdir -p "$TARGET_MOUNT/etc/skel/Applications/System"
            cp -r "$VTOYBOOT_SRC" "$TARGET_MOUNT/etc/skel/Applications/System/$VTOYBOOT_NAME"
            if [[ -n "${USERNAME:-}" && -d "$TARGET_MOUNT/home/$USERNAME" ]]; then
                mkdir -p "$TARGET_MOUNT/home/$USERNAME/Applications/System"
                cp -r "$VTOYBOOT_SRC" "$TARGET_MOUNT/home/$USERNAME/Applications/System/$VTOYBOOT_NAME"
                arch-chroot "$TARGET_MOUNT" chown -R "$USERNAME:$USERNAME" "/home/$USERNAME/Applications"
            fi
            rm -rf "$TARGET_MOUNT/var/tmp/vtoyboot-run"
            cp -r "$VTOYBOOT_SRC" "$TARGET_MOUNT/var/tmp/vtoyboot-run"
            VTOY_TARGET_DISK="/dev/vda"
            if [[ -f /tmp/velos-vtoy-loop.env ]]; then
                VTOY_TARGET_DISK=$(grep '^LOOP_DEV=' /tmp/velos-vtoy-loop.env | cut -d'"' -f2)
            fi
            arch-chroot "$TARGET_MOUNT" bash -c "cd /var/tmp/vtoyboot-run && bash vtoyboot.sh --yes ${VTOY_TARGET_DISK:+--disk \"$VTOY_TARGET_DISK\"}"
            rm -rf "$TARGET_MOUNT/var/tmp/vtoyboot-run"
        else
            echo "錯誤：解壓 vtoyboot-enhanced 後找不到 vtoyboot.sh。" >&2
            exit 1
        fi
    else
        echo "錯誤：無法取得最新版 vtoyboot-enhanced 下載連結。" >&2
        exit 1
    fi
fi

arch-chroot "$TARGET_MOUNT" mkinitcpio -P

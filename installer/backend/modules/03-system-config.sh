#!/usr/bin/env bash
set -euo pipefail
source "$INSTALLER_DIR/backend/lib/hardware.sh"

INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")
TIMEZONE=$(jq -r '.timezone // "Asia/Shanghai"' "$CONFIG_FILE")
LOCALE=$(jq -r '.locale // "zh_TW.UTF-8"' "$CONFIG_FILE")
HOSTNAME=$(jq -r '.hostname // "velos"' "$CONFIG_FILE")
USERNAME=$(jq -r '.username // ""' "$CONFIG_FILE")
PASSWORD=$(jq -r '.password // ""' "$CONFIG_FILE")
BOOTLOADER=$(jq -r '.bootloader // "systemd-boot"' "$CONFIG_FILE")
# vtoyboot 與純 UEFI Portable/VHD 鎖定使用 systemd-boot（不支援 limine 且不需 GRUB）
if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
    BOOTLOADER="systemd-boot"
fi
FS_TYPE=$(jq -r '.filesystem // "btrfs"' "$CONFIG_FILE")
if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
    GPU_VENDORS="amd intel nvidia"
else
    GPU_VENDORS=$(detect_gpu_vendors)
fi

report_progress 50 "正在套用 VelOS 系統級配置與時區語系..."

CONFIGS_DIR="${VELOS_CONFIGS_DIR:-$REPO_ROOT/configs}"

# 複製系統級配置覆蓋層
if [[ -d "$CONFIGS_DIR/system" ]]; then
    rsync -a --chown=root:root "$CONFIGS_DIR/system/" "$TARGET_MOUNT/"
fi


# 若選擇 Btrfs 且 mkinitcpio.conf 中尚未包含 btrfs 鉤子，僅在 filesystems 前安全插入 btrfs（保留原有 busybox/udev/quiet-init 架構）
if [[ "$FS_TYPE" == "btrfs" && -f "$TARGET_MOUNT/etc/mkinitcpio.conf" ]]; then
    if ! grep -Eq '^HOOKS=.*btrfs' "$TARGET_MOUNT/etc/mkinitcpio.conf"; then
        sed -i -E 's/^(HOOKS=.*)filesystems/\1btrfs filesystems/' "$TARGET_MOUNT/etc/mkinitcpio.conf"
    fi
fi


# 泛化 mkinitcpio.conf：一般安裝移除 ventoy 鉤子並依 GPU 裁剪 nvidia；Portable 模式保留 nvidia 模組以維持跨硬體相容性
INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")
NV_DRV=$(detect_nvidia_driver)
if [[ -f "$TARGET_MOUNT/etc/mkinitcpio.conf" ]]; then
    if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
        : # Portable 模式保留 nvidia nvidia_modeset nvidia_uvm nvidia_drm，並交由 vtoyboot 處理 ventoy 鉤子
    else
        sed -i -E 's/\bventoy\b//g' "$TARGET_MOUNT/etc/mkinitcpio.conf"
        if [[ "$GPU_VENDORS" != *"nvidia"* || "$NV_DRV" == "nouveau" ]]; then
            sed -i -E 's/\bnvidia(_modeset|_uvm|_drm)?\b//g' "$TARGET_MOUNT/etc/mkinitcpio.conf"
        fi
    fi
fi

# 基礎系統設定
if [[ "$INSTALL_MODE" == "oem" ]]; then
    arch-chroot "$TARGET_MOUNT" ln -sf "/usr/share/zoneinfo/UTC" /etc/localtime
    arch-chroot "$TARGET_MOUNT" hwclock --systohc
    for loc in en_US.UTF-8 zh_TW.UTF-8 zh_CN.UTF-8 ja_JP.UTF-8 ko_KR.UTF-8 de_DE.UTF-8 fr_FR.UTF-8 es_ES.UTF-8 ru_RU.UTF-8; do
        sed -i "s/^#${loc}/${loc}/" "$TARGET_MOUNT/etc/locale.gen"
    done
    arch-chroot "$TARGET_MOUNT" locale-gen
    echo "LANG=en_US.UTF-8" > "$TARGET_MOUNT/etc/locale.conf"
    echo "velos" > "$TARGET_MOUNT/etc/hostname"
    echo "%wheel ALL=(ALL:ALL) ALL" > "$TARGET_MOUNT/etc/sudoers.d/wheel"
    chmod 440 "$TARGET_MOUNT/etc/sudoers.d/wheel"
else
    arch-chroot "$TARGET_MOUNT" ln -sf "/usr/share/zoneinfo/$TIMEZONE" /etc/localtime
    arch-chroot "$TARGET_MOUNT" hwclock --systohc

    sed -i "s/^#${LOCALE}/${LOCALE}/" "$TARGET_MOUNT/etc/locale.gen"
    sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' "$TARGET_MOUNT/etc/locale.gen"
    arch-chroot "$TARGET_MOUNT" locale-gen
    echo "LANG=$LOCALE" > "$TARGET_MOUNT/etc/locale.conf"
    echo "$HOSTNAME" > "$TARGET_MOUNT/etc/hostname"

    # 建立使用者並使用 openssl 生成標準 SHA-512 雜湊直接寫入（確保密碼 100% 生效且不被特殊字元干擾）
    DISPLAY_NAME=$(jq -r '.display_name // ""' "$CONFIG_FILE" | tr -d ':\n\r')
    if [[ -n "$DISPLAY_NAME" ]]; then
        arch-chroot "$TARGET_MOUNT" useradd -m -G wheel,video,audio,input,storage -s /usr/bin/zsh -c "$DISPLAY_NAME" "$USERNAME"
    else
        arch-chroot "$TARGET_MOUNT" useradd -m -G wheel,video,audio,input,storage -s /usr/bin/zsh "$USERNAME"
    fi
    PASS_HASH=$(openssl passwd -6 "$PASSWORD")
    arch-chroot "$TARGET_MOUNT" usermod -p "$PASS_HASH" "$USERNAME"
    arch-chroot "$TARGET_MOUNT" usermod -p "$PASS_HASH" root
    arch-chroot "$TARGET_MOUNT" passwd -u "$USERNAME" 2>/dev/null || true
    echo "%wheel ALL=(ALL:ALL) ALL" > "$TARGET_MOUNT/etc/sudoers.d/wheel"
    chmod 440 "$TARGET_MOUNT/etc/sudoers.d/wheel"
fi

report_progress 60 "正在配置引導程式 ($BOOTLOADER) 與動態核心啟動參數..."

ROOT_PART=$(findmnt -n -o SOURCE "$TARGET_MOUNT")
ROOT_UUID=$(blkid -s UUID -o value "$ROOT_PART")

# 動態組裝 Kernel Parameters
KERNEL_PARAMS="rw quiet splash loglevel=3 rd.systemd.show_status=auto rd.udev.log_level=3 vt.global_cursor_default=0 preempt=lazy"
[[ "$FS_TYPE" == "btrfs" ]] && KERNEL_PARAMS="rootflags=subvol=@ $KERNEL_PARAMS"
if [[ "$GPU_VENDORS" == *"nvidia"* ]]; then
    KERNEL_PARAMS="$KERNEL_PARAMS nvidia.NVreg_EnableGpuFirmware=1 nvidia-drm.modeset=1 nvidia-drm.fbdev=1"
fi

# 決定安裝後開機選單是否隱藏：
# - Portable 模式（usb_ventoy / vtoy_image）：無條件隱藏（timeout=0，由外層 Ventoy 負責選單）
# - 本機 / OEM 模式：若當前引導程式僅有 VelOS 單一啟動項（無其它系統，或作為二級引導），則自動隱藏
IS_PORTABLE_MODE=false
if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
    IS_PORTABLE_MODE=true
fi

case "$BOOTLOADER" in
    systemd-boot)
        arch-chroot "$TARGET_MOUNT" bootctl install
        SD_TIMEOUT=0
        if [[ "$IS_PORTABLE_MODE" != "true" ]]; then
            OTHER_SD_ENTRIES=$(find "$TARGET_MOUNT/boot/loader/entries" -maxdepth 1 -type f -name '*.conf' ! -name 'velos.conf' 2>/dev/null | wc -l)
            if [[ "$OTHER_SD_ENTRIES" -gt 0 || -f "$TARGET_MOUNT/boot/EFI/Microsoft/Boot/bootmgfw.efi" ]]; then
                SD_TIMEOUT=3
            fi
        fi
        cat << BOOTEOF > "$TARGET_MOUNT/boot/loader/loader.conf"
default velos.conf
timeout ${SD_TIMEOUT}
console-mode max
editor no
BOOTEOF
        mkdir -p "$TARGET_MOUNT/boot/loader/entries"
        cat << ENTRYEOF > "$TARGET_MOUNT/boot/loader/entries/velos.conf"
title   VelOS Linux
linux   /vmlinuz-linux
initrd  /initramfs-linux.img
options root=UUID=${ROOT_UUID} ${KERNEL_PARAMS}
ENTRYEOF
        ;;
    grub)
        sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"${KERNEL_PARAMS}\"|" "$TARGET_MOUNT/etc/default/grub"
        arch-chroot "$TARGET_MOUNT" grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=VelOS
        arch-chroot "$TARGET_MOUNT" grub-mkconfig -o /boot/grub/grub.cfg
        GRUB_HIDE_MENU=true
        if [[ "$IS_PORTABLE_MODE" != "true" ]]; then
            # 計算 grub.cfg 中除了 VelOS/Arch 主項目與系統工具（UEFI/Memtest）之外的其它作業系統啟動項數量
            OTHER_GRUB_OS=$(grep -E "^menuentry " "$TARGET_MOUNT/boot/grub/grub.cfg" 2>/dev/null \
                | grep -viE "UEFI Firmware Settings|Memtest|Memory test|System shutdown|System restart" \
                | wc -l || true)
            if [[ "${OTHER_GRUB_OS:-0}" -gt 1 ]]; then
                GRUB_HIDE_MENU=false
            fi
        fi
        if [[ "$GRUB_HIDE_MENU" == "true" ]]; then
            sed -i -E 's|^#?GRUB_TIMEOUT=.*|GRUB_TIMEOUT=0|' "$TARGET_MOUNT/etc/default/grub"
            if grep -qE '^#?GRUB_TIMEOUT_STYLE=' "$TARGET_MOUNT/etc/default/grub"; then
                sed -i -E 's|^#?GRUB_TIMEOUT_STYLE=.*|GRUB_TIMEOUT_STYLE=hidden|' "$TARGET_MOUNT/etc/default/grub"
            else
                echo 'GRUB_TIMEOUT_STYLE=hidden' >> "$TARGET_MOUNT/etc/default/grub"
            fi
        else
            sed -i -E 's|^#?GRUB_TIMEOUT=.*|GRUB_TIMEOUT=3|' "$TARGET_MOUNT/etc/default/grub"
            if grep -qE '^#?GRUB_TIMEOUT_STYLE=' "$TARGET_MOUNT/etc/default/grub"; then
                sed -i -E 's|^#?GRUB_TIMEOUT_STYLE=.*|GRUB_TIMEOUT_STYLE=menu|' "$TARGET_MOUNT/etc/default/grub"
            else
                echo 'GRUB_TIMEOUT_STYLE=menu' >> "$TARGET_MOUNT/etc/default/grub"
            fi
        fi
        arch-chroot "$TARGET_MOUNT" grub-mkconfig -o /boot/grub/grub.cfg
        ;;
    limine)
        mkdir -p "$TARGET_MOUNT/boot/EFI/BOOT"
        cp "$TARGET_MOUNT/usr/share/limine/BOOTX64.EFI" "$TARGET_MOUNT/boot/EFI/BOOT/"
        # limine.conf 僅建立單一 VelOS 啟動項（無其它系統或 Portable 模式皆設為 0）
        cat << LIMINEEOF > "$TARGET_MOUNT/boot/limine.conf"
timeout: 0

/VelOS Linux
    protocol: linux
    kernel_path: boot():/vmlinuz-linux
    module_path: boot():/initramfs-linux.img
    kernel_cmdline: root=UUID=${ROOT_UUID} ${KERNEL_PARAMS}
LIMINEEOF
        ;;
esac

# 記錄安裝來源 ISO 的建置版本號
if [[ -f "$REPO_ROOT/BUILD_VERSION" ]]; then
    cp "$REPO_ROOT/BUILD_VERSION" "$TARGET_MOUNT/etc/velos-release"
fi

# 確保 /etc/sudoers 啟用 sudoers.d 目錄讀取
if ! grep -qE '^[@#]includedir /etc/sudoers.d' "$TARGET_MOUNT/etc/sudoers"; then
    echo "@includedir /etc/sudoers.d" >> "$TARGET_MOUNT/etc/sudoers"
fi

# 確保 VelOS 品牌 os-release 不被預設 arch 覆蓋（依 Arch 標準以 /usr/lib/os-release 為本體並軟連結至 /etc/os-release），並修正 dms-greeter 快取擁有者
if [[ -f "$CONFIGS_DIR/system/etc/os-release" ]]; then
    cp -f "$CONFIGS_DIR/system/etc/os-release" "$TARGET_MOUNT/usr/lib/os-release"
    ln -sf /usr/lib/os-release "$TARGET_MOUNT/etc/os-release"
fi
# 同步安裝時測速選定的最佳鏡像站設定至目標系統
cp -f /etc/pacman.d/mirrorlist "$TARGET_MOUNT/etc/pacman.d/mirrorlist" 2>/dev/null || true
cat << MIRROREOF > "$TARGET_MOUNT/etc/velos-mirrors.conf"
GITHUB_MIRROR="${GITHUB_MIRROR:-}"
AUR_URL="${AUR_URL:-https://aur.archlinux.org}"
MIRROREOF
if [[ -d "$TARGET_MOUNT/var/cache/dms-greeter" ]]; then
    arch-chroot "$TARGET_MOUNT" chown -R greeter:greeter /var/cache/dms-greeter 2>/dev/null || true
fi

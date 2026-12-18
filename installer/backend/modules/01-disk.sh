#!/usr/bin/env bash
set -euo pipefail

INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")
PART_MODE=$(jq -r '.partition_mode // "erase"' "$CONFIG_FILE")
DISK=$(jq -r '.disk // ""' "$CONFIG_FILE")
FS_TYPE=$(jq -r '.filesystem // "ext4"' "$CONFIG_FILE")

if [[ "${VELOS_TEST_MODE:-0}" == "1" ]]; then
    echo "[TEST-DRY-RUN] 模擬磁碟分區與映像準備（模式：$INSTALL_MODE | 磁碟：$DISK），不寫入任何實體磁碟或掛載點。"
    report_progress 12 "測試模式：已模擬磁碟與映像準備"
    exit 0
fi

umount -R "$TARGET_MOUNT" 2>/dev/null || true
rm -f /tmp/velos-vtoy-loop.env

if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
    # 若是由桌面啟動器直通 .vhd.vtoy 虛擬磁碟進 QEMU，/dev/vda 本身就是目標映像，直接進行分區與格式化即可
    if [[ "$INSTALL_MODE" == "vtoy_image" ]] && grep -qa "VELOS_DESKTOP_MODE=vhd" /sys/firmware/dmi/entries/11-0/raw /sys/class/dmi/id/oem_strings 2>/dev/null; then
        DISK=$(jq -r '.disk // "/dev/vda"' "$CONFIG_FILE")
        [[ -z "$DISK" ]] && DISK="/dev/vda"
        PART_MODE="erase"
    else
    VTOY_SIZE_GIB=$(jq -r '.vtoy_size_gib // 256' "$CONFIG_FILE")
    VTOY_LANG=$(jq -r '.vtoy_lang // "zh_TW"' "$CONFIG_FILE")
    VTOY_CUSTOM_DIR=$(jq -r '.vtoy_custom_dir // ""' "$CONFIG_FILE")
    VTOY_HOST_MOUNT=$(jq -r '.vtoy_mount // ""' "$CONFIG_FILE")
    USB_INSTALL_SYS=$(jq -r '.usb_install_system // true' "$CONFIG_FILE")
    USB_COPY_ISO=$(jq -r '.usb_copy_iso // false' "$CONFIG_FILE")
    MOUNTED_BY_US="false"

    if [[ "$INSTALL_MODE" == "usb_ventoy" ]]; then
        report_progress 3 "正在下載最新版 Ventoy 並初始化隨身碟 $DISK..."
        umount "${DISK}"* 2>/dev/null || true
        VTOY_TMP="/tmp/velos-ventoy"
        rm -rf "$VTOY_TMP" && mkdir -p "$VTOY_TMP"
        VTOY_URL=$(fetch_github_release_url "ventoy/Ventoy" "linux\\.tar\\.gz$" || true)
        if [[ -z "$VTOY_URL" || "$VTOY_URL" == "null" ]]; then
            echo "錯誤：無法從 GitHub 取得最新版 Ventoy 下載連結。" >&2
            exit 1
        fi
        retry_cmd curl -fL --connect-timeout 15 --speed-time 30 --speed-limit 1024 "$VTOY_URL" -o "$VTOY_TMP/ventoy.tar.gz"
        tar -xzf "$VTOY_TMP/ventoy.tar.gz" -C "$VTOY_TMP"
        VTOY_SCRIPT=$(find "$VTOY_TMP" -maxdepth 3 -type f -name "Ventoy2Disk.sh" | head -n1)
        if [[ -z "$VTOY_SCRIPT" ]]; then
            echo "錯誤：解壓 Ventoy 後找不到 Ventoy2Disk.sh。" >&2
            exit 1
        fi
        (cd "$(dirname "$VTOY_SCRIPT")" && printf 'y\ny\n' | bash ./Ventoy2Disk.sh -I -g "$DISK")
        partprobe "$DISK"
        sleep 2

        VTOY_DATA_PART="${DISK}1"
        [[ "$DISK" == *"nvme"* || "$DISK" == *"mmcblk"* ]] && VTOY_DATA_PART="${DISK}p1"
        VTOY_HOST_MOUNT="/mnt/velos-vtoy-host"
        mkdir -p "$VTOY_HOST_MOUNT"
        mount "$VTOY_DATA_PART" "$VTOY_HOST_MOUNT"
        MOUNTED_BY_US="true"
    fi

    if [[ -n "$VTOY_CUSTOM_DIR" ]]; then
        VTOY_IMG_DIR="$VTOY_CUSTOM_DIR"
        VTOY_BASE_DIR="$(dirname "$(dirname "$VTOY_IMG_DIR")")"
    else
        VTOY_BASE_DIR="$VTOY_HOST_MOUNT/ventoy"
        VTOY_IMG_DIR="$VTOY_BASE_DIR/Images/System"
    fi

    VTOY_IMG_PATH="$VTOY_IMG_DIR/VelOS-Portable.vhd.vtoy"
    VTOY_IMG_REL="/ventoy/Images/System/VelOS-Portable.vhd.vtoy"
    VTOY_ISO_DIR="$VTOY_BASE_DIR/Images/ISO"
    VTOY_ISO_PATH="$VTOY_ISO_DIR/VelOS.iso"
    VTOY_ISO_REL="/ventoy/Images/ISO/VelOS.iso"

    report_progress 5 "正在部署 Ventoy 主題與配置..."
    mkdir -p "$VTOY_BASE_DIR"
    CONFIGS_DIR="${VELOS_CONFIGS_DIR:-$REPO_ROOT/configs}"
    if [[ -d "$CONFIGS_DIR/ventoy/vel_theme" ]]; then
        cp -rf "$CONFIGS_DIR/ventoy/vel_theme" "$VTOY_BASE_DIR/"
    fi
    if [[ -f "$CONFIGS_DIR/ventoy/PingFangTC-Regular.otf" ]]; then
        cp -f "$CONFIGS_DIR/ventoy/PingFangTC-Regular.otf" "$VTOY_BASE_DIR/"
    fi

    if [[ "$INSTALL_MODE" == "vtoy_image" ]]; then
        USB_INSTALL_SYS="true"
        USB_COPY_ISO="false"
    fi

    python3 "$INSTALLER_DIR/backend/lib/vhd_helper.py" setup-ventoy \
        "$VTOY_BASE_DIR" "$VTOY_LANG" "$VTOY_IMG_REL" "$USB_INSTALL_SYS" "$USB_COPY_ISO" "$VTOY_ISO_REL"

    if [[ "$USB_COPY_ISO" == "true" ]]; then
        report_progress 6 "正在複製 VelOS.iso 至 $VTOY_ISO_PATH..."
        mkdir -p "$VTOY_ISO_DIR"
        BOOT_SRC=$(findmnt -n -o SOURCE /run/archiso/bootmnt 2>/dev/null || true)
        ISO_FILE_SRC=""
        if grep -q "img_loop=" /proc/cmdline; then
            IMG_LOOP_REL=$(sed -n 's/.*img_loop=\([^ ]*\).*/\1/p' /proc/cmdline)
            [[ -f "/run/archiso/img_dev${IMG_LOOP_REL}" ]] && ISO_FILE_SRC="/run/archiso/img_dev${IMG_LOOP_REL}"
        fi
        if [[ -n "$ISO_FILE_SRC" && -f "$ISO_FILE_SRC" ]]; then
            cp -f "$ISO_FILE_SRC" "$VTOY_ISO_PATH"
        elif [[ -b "$BOOT_SRC" ]]; then
            dd if="$BOOT_SRC" of="$VTOY_ISO_PATH" bs=4M status=none || true
        fi
    fi

    if [[ "$USB_INSTALL_SYS" != "true" ]]; then
        cat << ENVEOF > /tmp/velos-vtoy-loop.env
LOOP_DEV=""
VTOY_HOST_MOUNT="$VTOY_HOST_MOUNT"
MOUNTED_BY_US="$MOUNTED_BY_US"
ENVEOF
        report_progress 100 "Ventoy 隨身碟已準備完成！"
        exit 0
    fi

    mkdir -p "$VTOY_IMG_DIR"
    report_progress 7 "正在建立 ${VTOY_SIZE_GIB} GB 固定大小 .vhd.vtoy 虛擬磁碟..."
    python3 "$INSTALLER_DIR/backend/lib/vhd_helper.py" create-vhd "$VTOY_IMG_PATH" "$VTOY_SIZE_GIB"

    LOOP_DEV=$(losetup -f --show -P "$VTOY_IMG_PATH")
    cat << ENVEOF > /tmp/velos-vtoy-loop.env
LOOP_DEV="$LOOP_DEV"
VTOY_HOST_MOUNT="$VTOY_HOST_MOUNT"
MOUNTED_BY_US="$MOUNTED_BY_US"
ENVEOF
    DISK="$LOOP_DEV"
    PART_MODE="erase"
    fi
fi

if [[ "$PART_MODE" == "manual" ]]; then
    PART_EFI=$(jq -r '.efi_part // ""' "$CONFIG_FILE")
    FORMAT_EFI=$(jq -r '.format_efi // false' "$CONFIG_FILE")
    PART_ROOT=$(jq -r '.root_part // ""' "$CONFIG_FILE")
    PART_HOME=$(jq -r '.home_part // ""' "$CONFIG_FILE")
    FORMAT_HOME=$(jq -r '.format_home // false' "$CONFIG_FILE")

    if [[ ! -b "$PART_EFI" || ! -b "$PART_ROOT" ]]; then
        echo "錯誤：手動分區模式下未指定有效的 EFI 或根分區。" >&2
        exit 1
    fi
    if [[ "$PART_EFI" == "$PART_ROOT" ]]; then
        echo "錯誤：EFI 與根分區不能相同。" >&2
        exit 1
    fi

    report_progress 5 "正在準備手動指定的分區（不抹除整顆硬碟）..."
    umount "$PART_EFI" 2>/dev/null || true
    umount "$PART_ROOT" 2>/dev/null || true
    [[ -n "$PART_HOME" ]] && umount "$PART_HOME" 2>/dev/null || true

    EFI_FS=$(blkid -s TYPE -o value "$PART_EFI" 2>/dev/null || true)
    if [[ "$FORMAT_EFI" == "true" || -z "$EFI_FS" ]]; then
        report_progress 8 "正在格式化 EFI 分區 $PART_EFI..."
        mkfs.fat -F32 -n "EFI" "$PART_EFI"
    fi
else
    report_progress 5 "正在清理並分割磁碟 $DISK..."
    wipefs -af "$DISK"
    parted -s "$DISK" mklabel gpt
    parted -s "$DISK" mkpart "EFI" fat32 1MiB 1025MiB
    parted -s "$DISK" set 1 esp on
    parted -s "$DISK" mkpart "VELOS_ROOT" "$FS_TYPE" 1025MiB 100%

    partprobe "$DISK"
    sleep 2

    # 處理 NVMe (nvme0n1p1)、MMC (mmcblk0p1)、Loop (loop1p1) 與 SATA/VirtIO (sda1/vda1) 分區命名差異
    if [[ "$DISK" == *"nvme"* || "$DISK" == *"mmcblk"* || "$DISK" == *"loop"* ]]; then
        PART_EFI="${DISK}p1"
        PART_ROOT="${DISK}p2"
    else
        PART_EFI="${DISK}1"
        PART_ROOT="${DISK}2"
    fi

    report_progress 10 "正在格式化分區 ($FS_TYPE)..."
    mkfs.fat -F32 -n "EFI" "$PART_EFI"
    PART_HOME=""
    FORMAT_HOME="false"
fi

report_progress 10 "正在格式化並掛載根分區 $PART_ROOT ($FS_TYPE)..."
if [[ "$FS_TYPE" == "btrfs" ]]; then
    mkfs.btrfs -f -L "VelOS" "$PART_ROOT"
    mount "$PART_ROOT" "$TARGET_MOUNT"
    btrfs subvolume create "$TARGET_MOUNT/@"
    [[ -z "$PART_HOME" ]] && btrfs subvolume create "$TARGET_MOUNT/@home"
    btrfs subvolume create "$TARGET_MOUNT/@var_log"
    umount "$TARGET_MOUNT"

    MOUNT_OPTS="noatime,compress=zstd:1,space_cache=v2"
    mount -o "${MOUNT_OPTS},subvol=@" "$PART_ROOT" "$TARGET_MOUNT"
    mkdir -p "$TARGET_MOUNT"/{boot,home,var/log}
    [[ -z "$PART_HOME" ]] && mount -o "${MOUNT_OPTS},subvol=@home" "$PART_ROOT" "$TARGET_MOUNT/home"
    mount -o "${MOUNT_OPTS},subvol=@var_log" "$PART_ROOT" "$TARGET_MOUNT/var/log"
else
    mkfs.ext4 -F -L "VelOS" "$PART_ROOT"
    mount "$PART_ROOT" "$TARGET_MOUNT"
    mkdir -p "$TARGET_MOUNT"/{boot,home}
fi

if [[ -n "$PART_HOME" && -b "$PART_HOME" ]]; then
    HOME_FS=$(blkid -s TYPE -o value "$PART_HOME" 2>/dev/null || true)
    if [[ "$FORMAT_HOME" == "true" || -z "$HOME_FS" ]]; then
        mkfs.ext4 -F -L "VelOS_Home" "$PART_HOME"
    fi
    mount "$PART_HOME" "$TARGET_MOUNT/home"
fi

mount "$PART_EFI" "$TARGET_MOUNT/boot"

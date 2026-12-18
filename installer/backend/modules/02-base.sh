#!/usr/bin/env bash
set -euo pipefail
source "$INSTALLER_DIR/backend/lib/hardware.sh"

BOOTLOADER=$(jq -r '.bootloader // "systemd-boot"' "$CONFIG_FILE")
INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")
CPU_VENDOR=$(detect_cpu_vendor)
if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
    GPU_VENDORS="amd intel nvidia"
    CPU_VENDOR="both"
else
    GPU_VENDORS=$(detect_gpu_vendors)
fi

report_progress 15 "正在更新鏡像站金鑰並解析套件清單..."
retry_cmd pacman -Syy --noconfirm archlinux-keyring

PKGS=("linux" "linux-headers" "linux-firmware" "base-devel" "networkmanager" "zsh" "git")

# 依 CPU 加入微碼（Portable 模式同時納入 Intel 與 AMD 微碼，並補齊全部 linux-firmware 子套件）
[[ "$CPU_VENDOR" == "intel" || "$CPU_VENDOR" == "both" ]] && PKGS+=("intel-ucode")
[[ "$CPU_VENDOR" == "amd" || "$CPU_VENDOR" == "both" ]] && PKGS+=("amd-ucode")
if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
    while IFS= read -r fw_pkg; do
        [[ -n "$fw_pkg" ]] && PKGS+=("$fw_pkg")
    done < <(pacman -Ssq "^linux-firmware" 2>/dev/null || true)
fi

# 讀取核心基礎套件清單
while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" =~ ^# ]] && continue
    PKGS+=("$line")
done < "$REPO_ROOT/packages/core/base.txt"

# 讀取選擇的引導器套件
if [[ -f "$REPO_ROOT/packages/bootloaders/${BOOTLOADER}.txt" ]]; then
    while IFS= read -r line || [[ -n "$line" ]]; do
        [[ -z "$line" || "$line" =~ ^# ]] && continue
        PKGS+=("$line")
    done < "$REPO_ROOT/packages/bootloaders/${BOOTLOADER}.txt"
fi

# 依硬體偵測與世代自動追加顯示驅動
for gpu in $GPU_VENDORS; do
    if [[ "$gpu" == "nvidia" ]]; then
        if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
            NV_DRV="nvidia-open"
        else
            NV_DRV=$(detect_nvidia_driver)
        fi
        if [[ "$NV_DRV" == "nvidia-open" && -f "$REPO_ROOT/packages/drivers/nvidia.txt" ]]; then
            while IFS= read -r line || [[ -n "$line" ]]; do
                [[ -z "$line" || "$line" =~ ^# ]] && continue
                PKGS+=("$line")
            done < "$REPO_ROOT/packages/drivers/nvidia.txt"
        else
            # 舊架構 (580xx / 470xx / nouveau) 先裝 mesa 確保基本圖形顯示，AUR 專版驅動於桌面階段補齊
            PKGS+=("mesa")
        fi
    elif [[ -f "$REPO_ROOT/packages/drivers/${gpu}.txt" ]]; then
        while IFS= read -r line || [[ -n "$line" ]]; do
            [[ -z "$line" || "$line" =~ ^# ]] && continue
            PKGS+=("$line")
        done < "$REPO_ROOT/packages/drivers/${gpu}.txt"
    fi
done

report_progress 25 "正在透過 pacstrap 安裝最新核心與系統基礎套件..."
PAC_OK="false"
for attempt in 1 2 3 4 5; do
    if pacstrap -K "$TARGET_MOUNT" "${PKGS[@]}"; then
        PAC_OK="true"
        break
    fi
    echo "[警告] pacstrap 失敗（第 ${attempt}/5 次），重新整理套件資料庫後重試..." >&2
    rm -f "$TARGET_MOUNT/var/lib/pacman/sync/"*.db 2>/dev/null || true
    pacman -Syy --noconfirm >/dev/null 2>&1 || true
    sleep 3
done
if [[ "$PAC_OK" != "true" ]]; then
    echo "[錯誤] pacstrap 安裝基礎系統失敗（已重試 5 次），中止安裝。" >&2
    exit 1
fi

report_progress 45 "正在生成 fstab 掛載表..."
genfstab -U "$TARGET_MOUNT" >> "$TARGET_MOUNT/etc/fstab"

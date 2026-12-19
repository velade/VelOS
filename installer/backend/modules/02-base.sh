#!/usr/bin/env bash
set -euo pipefail
source "$INSTALLER_DIR/backend/lib/hardware.sh"

BOOTLOADER=$(jq -r '.bootloader // "systemd-boot"' "$CONFIG_FILE")
INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")
# vtoyboot 與純 UEFI Portable/VHD 鎖定使用 systemd-boot（不支援 limine 且不需 GRUB）
if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
    BOOTLOADER="systemd-boot"
fi
INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")
CPU_VENDOR=$(detect_cpu_vendor)
if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
    GPU_VENDORS="amd intel nvidia"
    CPU_VENDOR="both"
else
    GPU_VENDORS=$(detect_gpu_vendors)
fi

HAS_OFFLINE_REPO=false
if [[ -f "$REPO_ROOT/OFFLINE_MODE" && -d "$REPO_ROOT/offline-repo" ]]; then
    HAS_OFFLINE_REPO=true
fi
USE_ONLINE=true
if [[ "$HAS_OFFLINE_REPO" == "true" && "${VELOS_HAS_NETWORK:-false}" != "true" ]]; then
    USE_ONLINE=false
fi

if [[ "$USE_ONLINE" == "true" ]]; then
    report_progress 15 "正在更新鏡像站金鑰並解析套件清單..."
    if [[ "$HAS_OFFLINE_REPO" == "true" ]]; then
        pacman -Syy --noconfirm archlinux-keyring || { echo "[回落] 線上更新金鑰失敗，改用離線套件倉庫。" >&2; USE_ONLINE=false; }
    else
        retry_cmd pacman -Syy --noconfirm archlinux-keyring
    fi
else
    report_progress 15 "目前無網路連線，切換至離線套件倉庫並解析套件清單..."
fi

PKGS=("linux" "linux-headers" "linux-firmware" "base-devel" "networkmanager" "zsh" "git")

# 依 CPU 加入微碼（Portable 模式同時納入 Intel 與 AMD 微碼，並補齊全部 linux-firmware 子套件）
[[ "$CPU_VENDOR" == "intel" || "$CPU_VENDOR" == "both" ]] && PKGS+=("intel-ucode")
[[ "$CPU_VENDOR" == "amd" || "$CPU_VENDOR" == "both" ]] && PKGS+=("amd-ucode")
if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
    while IFS= read -r fw_pkg; do
        [[ -n "$fw_pkg" ]] && PKGS+=("$fw_pkg")
    done < <(pacman -Ssq "^linux-firmware" 2>/dev/null || true)
fi

PACKAGES_DIR="${VELOS_PACKAGES_DIR:-$REPO_ROOT/packages}"
if [[ ! -d "$PACKAGES_DIR/core" ]]; then
    PACKAGES_DIR="$REPO_ROOT/packages"
fi

# 讀取核心基礎套件清單
while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" =~ ^# ]] && continue
    PKGS+=("$line")
done < "$PACKAGES_DIR/core/base.txt"

# 讀取選擇的引導器套件
if [[ -f "$PACKAGES_DIR/bootloaders/${BOOTLOADER}.txt" ]]; then
    while IFS= read -r line || [[ -n "$line" ]]; do
        [[ -z "$line" || "$line" =~ ^# ]] && continue
        PKGS+=("$line")
    done < "$PACKAGES_DIR/bootloaders/${BOOTLOADER}.txt"
fi

# 依硬體偵測與世代自動追加顯示驅動
for gpu in $GPU_VENDORS; do
    if [[ "$gpu" == "nvidia" ]]; then
        if [[ "$INSTALL_MODE" == "usb_ventoy" || "$INSTALL_MODE" == "vtoy_image" ]]; then
            NV_DRV="nvidia-open"
        else
            NV_DRV=$(detect_nvidia_driver)
        fi
        if [[ "$NV_DRV" == "nvidia-open" && -f "$PACKAGES_DIR/drivers/nvidia.txt" ]]; then
            while IFS= read -r line || [[ -n "$line" ]]; do
                [[ -z "$line" || "$line" =~ ^# ]] && continue
                PKGS+=("$line")
            done < "$PACKAGES_DIR/drivers/nvidia.txt"
        else
            # 舊架構 (580xx / 470xx / nouveau) 先裝 mesa 確保基本圖形顯示，AUR 專版驅動於桌面階段補齊
            PKGS+=("mesa")
        fi
    elif [[ -f "$PACKAGES_DIR/drivers/${gpu}.txt" ]]; then
        while IFS= read -r line || [[ -n "$line" ]]; do
            [[ -z "$line" || "$line" =~ ^# ]] && continue
            PKGS+=("$line")
        done < "$PACKAGES_DIR/drivers/${gpu}.txt"
    fi
done

report_progress 25 "正在透過 pacstrap 安裝最新核心與系統基礎套件..."
PAC_OK="false"
if [[ "$USE_ONLINE" == "true" ]]; then
    max_tries=5
    [[ "$HAS_OFFLINE_REPO" == "true" ]] && max_tries=2
    for attempt in $(seq 1 "$max_tries"); do
        if pacstrap -K "$TARGET_MOUNT" "${PKGS[@]}"; then
            PAC_OK="true"
            break
        fi
        echo "[警告] pacstrap 失敗（第 ${attempt}/${max_tries} 次），重新整理套件資料庫後重試..." >&2
        rm -f "$TARGET_MOUNT/var/lib/pacman/sync/"*.db 2>/dev/null || true
        pacman -Syy --noconfirm >/dev/null 2>&1 || true
        sleep 3
    done
fi
if [[ "$PAC_OK" != "true" && "$HAS_OFFLINE_REPO" == "true" ]]; then
    echo "[回落] 使用 ISO 內建離線套件倉庫執行 pacstrap..." >&2
    OFFLINE_PAC_CONF="/tmp/velos-offline-pacman.conf"
    cat << EOF > "$OFFLINE_PAC_CONF"
[options]
HoldPkg     = pacman glibc
Architecture = auto
SigLevel    = Optional TrustAll

[velos-offline]
SigLevel = Optional TrustAll
Server = file://$REPO_ROOT/offline-repo
EOF
    if pacstrap -K -C "$OFFLINE_PAC_CONF" "$TARGET_MOUNT" "${PKGS[@]}"; then
        PAC_OK="true"
    fi
    rm -f "$OFFLINE_PAC_CONF"
fi
if [[ "$PAC_OK" != "true" ]]; then
    echo "[錯誤] pacstrap 安裝基礎系統失敗，中止安裝。" >&2
    exit 1
fi

report_progress 45 "正在生成 fstab 掛載表..."
genfstab -U "$TARGET_MOUNT" >> "$TARGET_MOUNT/etc/fstab"

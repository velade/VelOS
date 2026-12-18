#!/usr/bin/env bash
set -euo pipefail

report_progress 68 "正在同步軟體源並安裝 VelOS 桌面環境、輸入法與主題組件..."

# 確保目標系統擁有與 Live 環境一致的鏡像站列表
cp /etc/pacman.d/mirrorlist "$TARGET_MOUNT/etc/pacman.d/mirrorlist"

INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")

PACKAGES_DIR="${VELOS_PACKAGES_DIR:-$REPO_ROOT/packages}"
if [[ ! -d "$PACKAGES_DIR/core" ]]; then
    PACKAGES_DIR="$REPO_ROOT/packages"
fi

DESKTOP_PKGS=()
while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" =~ ^# ]] && continue
    DESKTOP_PKGS+=("$line")
done < "$PACKAGES_DIR/core/desktop.txt"

if [[ "$INSTALL_MODE" == "oem" ]]; then
    DESKTOP_PKGS+=("cage" "pyside6" "qt6-svg")
fi

DESK_OK="false"
if [[ ! -f "$REPO_ROOT/OFFLINE_MODE" || "${VELOS_HAS_NETWORK:-false}" == "true" ]]; then
    if [[ -f "$REPO_ROOT/OFFLINE_MODE" ]]; then
        if arch-chroot "$TARGET_MOUNT" pacman -Syu --noconfirm --needed "${DESKTOP_PKGS[@]}"; then
            DESK_OK="true"
        else
            echo "[回落] 線上安裝桌面組件失敗，改用 ISO 內建離線套件倉庫..." >&2
        fi
    else
        retry_cmd arch-chroot "$TARGET_MOUNT" pacman -Syu --noconfirm --needed "${DESKTOP_PKGS[@]}"
        DESK_OK="true"
    fi
fi

if [[ "$DESK_OK" != "true" && -f "$REPO_ROOT/OFFLINE_MODE" && -d "$REPO_ROOT/offline-repo" ]]; then
    mkdir -p "$TARGET_MOUNT/opt/velos-offline-repo"
    cp -f "$REPO_ROOT/offline-repo/"* "$TARGET_MOUNT/opt/velos-offline-repo/"
    if ! grep -q "\[velos-offline\]" "$TARGET_MOUNT/etc/pacman.conf" 2>/dev/null; then
        cat << 'REPOEOF' >> "$TARGET_MOUNT/etc/pacman.conf"

[velos-offline]
SigLevel = Optional TrustAll
Server = file:///opt/velos-offline-repo
REPOEOF
    fi
    arch-chroot "$TARGET_MOUNT" pacman -Sy --noconfirm
    arch-chroot "$TARGET_MOUNT" pacman -S --noconfirm --needed "${DESKTOP_PKGS[@]}"
elif [[ "$DESK_OK" != "true" ]]; then
    echo "[錯誤] 桌面組件安裝失敗。" >&2
    exit 1
fi

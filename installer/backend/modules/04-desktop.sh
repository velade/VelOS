#!/usr/bin/env bash
set -euo pipefail

report_progress 68 "正在同步軟體源並安裝 VelOS 桌面環境、輸入法與主題組件..."

# 確保目標系統擁有與 Live 環境一致的鏡像站列表
cp /etc/pacman.d/mirrorlist "$TARGET_MOUNT/etc/pacman.d/mirrorlist"

INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")

DESKTOP_PKGS=()
while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" =~ ^# ]] && continue
    DESKTOP_PKGS+=("$line")
done < "$REPO_ROOT/packages/core/desktop.txt"

if [[ "$INSTALL_MODE" == "oem" ]]; then
    DESKTOP_PKGS+=("cage" "pyside6" "qt6-svg")
fi

retry_cmd arch-chroot "$TARGET_MOUNT" pacman -Syu --noconfirm --needed "${DESKTOP_PKGS[@]}"

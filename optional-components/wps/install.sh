#!/usr/bin/env bash
set -euo pipefail

LOCALE=$(jq -r '.locale // "en_US.UTF-8"' "$CONFIG_FILE")
LOCALE_LOWER=$(echo "${LOCALE%%.*}" | tr '[:upper:]_' '[:lower:]-')
MUI_PKG="wps-office-mui-${LOCALE_LOWER}"

echo "==> 依安裝語言 ($LOCALE) 檢查 WPS 語言套件：$MUI_PKG"

BUILD_USER="$TARGET_USER"
TEMP_BUILDER="false"
if [[ "$INSTALL_MODE" == "oem" || -z "$BUILD_USER" ]] || ! arch-chroot "$TARGET_MOUNT" id "$BUILD_USER" >/dev/null 2>&1; then
    BUILD_USER="_velos_wps_builder"
    TEMP_BUILDER="true"
    arch-chroot "$TARGET_MOUNT" useradd -m -s /bin/bash "$BUILD_USER"
    echo "${BUILD_USER} ALL=(ALL) NOPASSWD: ALL" > "$TARGET_MOUNT/etc/sudoers.d/99-velos-wps-builder"
fi

if arch-chroot "$TARGET_MOUNT" su - "$BUILD_USER" -c "yay -Si '$MUI_PKG'" >/dev/null 2>&1; then
    echo "==> 找到對應語言套件 $MUI_PKG，開始安裝..."
    arch-chroot "$TARGET_MOUNT" su - "$BUILD_USER" -c "yay -S --noconfirm --needed --answerdiff None --answerclean None --answeredit None --answerupgrade None --batchinstall '$MUI_PKG'" < /dev/null || true
else
    echo "[提示] AUR 找不到對應的 $MUI_PKG 語言套件，已略過（維持預設介面語言）。"
fi

if [[ "$TEMP_BUILDER" == "true" ]]; then
    rm -f "$TARGET_MOUNT/etc/sudoers.d/99-velos-wps-builder"
    arch-chroot "$TARGET_MOUNT" userdel -r "$BUILD_USER" 2>/dev/null || true
fi

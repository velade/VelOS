#!/usr/bin/env bash
set -euo pipefail

echo "==> 設定 fcitx5-vinput 語音輸入服務與本地離線模型..."

# 1. 全域啟用 vinput-daemon 使用者服務（含既有使用者與未來新建立帳號）
if [[ -f "$TARGET_MOUNT/usr/share/systemd/user/vinput-daemon.service" ]]; then
    arch-chroot "$TARGET_MOUNT" systemctl --global enable vinput-daemon.service >/dev/null 2>&1 || true
fi

# 2. 確保 provider 腳本具可執行權限
for base_home in "$TARGET_MOUNT/etc/skel" "$TARGET_MOUNT/home/${TARGET_USER:-}"; do
    [[ -n "$base_home" && -d "$base_home" ]] || continue
    if [[ -f "$base_home/.local/share/vinput/providers/iflyime/streaming" ]]; then
        chmod 755 "$base_home/.local/share/vinput/providers/iflyime/streaming"
    fi
done

# 3. 嘗試預先下載預設離線備援模型（失敗僅提醒，不中斷系統安裝）
if [[ "$INSTALL_MODE" != "oem" && -n "${TARGET_USER:-}" && -d "$TARGET_MOUNT/home/$TARGET_USER" ]]; then
    arch-chroot "$TARGET_MOUNT" chown -R "${TARGET_USER}:${TARGET_USER}" \
        "/home/${TARGET_USER}/.config/vinput" \
        "/home/${TARGET_USER}/.config/fcitx5/conf/vinput.conf" \
        "/home/${TARGET_USER}/.local/share/vinput" 2>/dev/null || true

    echo "==> 嘗試下載離線語音辨識模型 onnx-xasr-zh-en-960ms-punct-stream（約 128 MB）..."
    if ! timeout 180 arch-chroot "$TARGET_MOUNT" su - "$TARGET_USER" -c \
        "vinput model add onnx-xasr-zh-en-960ms-punct-stream" < /dev/null; then
        echo "[提醒] 離線模型下載逾時或失敗，不影響系統安裝。進入桌面後可隨時執行："
        echo "       vinput model add onnx-xasr-zh-en-960ms-punct-stream"
    fi
fi

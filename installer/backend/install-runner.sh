#!/usr/bin/env bash
set -euo pipefail

export CONFIG_FILE="${1:-/tmp/velos-install.json}"
PHASE="${2:-all}"
export INSTALLER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export REPO_ROOT="$(cd "$INSTALLER_DIR/.." && pwd)"
export TARGET_MOUNT="/mnt"
export LOG_FILE="/tmp/velos-install.log"

if [[ "$PHASE" == "config" ]]; then
    exec > >(tee -a "$LOG_FILE") 2>&1
else
    : > "$LOG_FILE"
    exec > >(tee -a "$LOG_FILE") 2>&1
fi

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "ERROR: 找不到安裝設定檔 $CONFIG_FILE"
    exit 1
fi

source "$INSTALLER_DIR/backend/lib/hardware.sh"

report_progress() {
    echo "PROGRESS:$1:$2"
}
export -f report_progress

retry_cmd() {
    local max_attempts="${RETRY_MAX_ATTEMPTS:-5}"
    local delay="${RETRY_DELAY_SECONDS:-3}"
    local attempt=1
    local rc=0

    while (( attempt <= max_attempts )); do
        if "$@"; then
            return 0
        fi
        rc=$?
        if (( attempt == max_attempts )); then
            echo "[錯誤] 指令執行失敗（已重試 ${max_attempts} 次）：$*" >&2
            return "$rc"
        fi
        echo "[警告] 網路連線或操作不穩定（第 ${attempt}/${max_attempts} 次失敗，${delay} 秒後重試）..." >&2
        sleep "$delay"
        (( attempt++ ))
        (( delay = delay < 15 ? delay * 2 : 15 ))
    done
    return "$rc"
}
export -f retry_cmd

fetch_github_release_url() {
    local repo="$1"
    local asset_regex="$2"
    local url=""
    local attempt=1
    local max_attempts="${RETRY_MAX_ATTEMPTS:-5}"
    local delay="${RETRY_DELAY_SECONDS:-3}"

    while (( attempt <= max_attempts )); do
        url=$(curl -fsSL --connect-timeout 10 --max-time 30 \
            "https://api.github.com/repos/${repo}/releases/latest" 2>/dev/null \
            | jq -r --arg re "$asset_regex" '.assets[] | select(.name | test($re)) | .browser_download_url' \
            | head -n1 || true)
        if [[ -n "$url" && "$url" != "null" ]]; then
            printf '%s\n' "$url"
            return 0
        fi

        # 備援方案：若 GitHub API 限流或暫時無法存取，改從 releases/latest 跳轉與 expanded_assets 解析
        local latest_eff tag rel_path
        latest_eff=$(curl -fsSLI --connect-timeout 10 --max-time 20 -o /dev/null -w '%{url_effective}' \
            "https://github.com/${repo}/releases/latest" 2>/dev/null || true)
        tag="${latest_eff##*/}"
        if [[ -n "$tag" && "$tag" != "latest" ]]; then
            rel_path=$(curl -fsSL --connect-timeout 10 --max-time 30 \
                "https://github.com/${repo}/releases/expanded_assets/${tag}" 2>/dev/null \
                | grep -oE "/${repo}/releases/download/[^\"]+" \
                | grep -E "$asset_regex" \
                | head -n1 || true)
            if [[ -n "$rel_path" ]]; then
                printf 'https://github.com%s\n' "$rel_path"
                return 0
            fi
        fi

        if (( attempt == max_attempts )); then
            break
        fi
        echo "[警告] 無法取得 ${repo} 下載連結（第 ${attempt}/${max_attempts} 次失敗，${delay} 秒後重試）..." >&2
        sleep "$delay"
        (( attempt++ ))
        (( delay = delay < 15 ? delay * 2 : 15 ))
    done
    return 1
}
export -f fetch_github_release_url

INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")
USB_INSTALL_SYS=$(jq -r '.usb_install_system // true' "$CONFIG_FILE")

case "$PHASE" in
    base)
        MODULES=("01-disk.sh" "02-base.sh")
        [[ "$INSTALL_MODE" == "usb_ventoy" && "$USB_INSTALL_SYS" == "false" ]] && MODULES=("01-disk.sh")
        ;;
    config)
        MODULES=("03-system-config.sh" "04-desktop.sh" "05-user-config.sh" "06-post-install.sh")
        [[ "$INSTALL_MODE" == "usb_ventoy" && "$USB_INSTALL_SYS" == "false" ]] && MODULES=()
        ;;
    *)
        MODULES=("01-disk.sh" "02-base.sh" "03-system-config.sh" "04-desktop.sh" "05-user-config.sh" "06-post-install.sh")
        [[ "$INSTALL_MODE" == "usb_ventoy" && "$USB_INSTALL_SYS" == "false" ]] && MODULES=("01-disk.sh")
        ;;
esac

for mod in "${MODULES[@]}"; do
    MOD_PATH="$INSTALLER_DIR/backend/modules/$mod"
    if [[ -f "$MOD_PATH" ]]; then
        echo "==> 執行模組: $mod"
        bash "$MOD_PATH"
    fi
done

if [[ "$PHASE" != "base" ]]; then
    sync
    mkdir -p "$TARGET_MOUNT/var/log"
    cp -f "$LOG_FILE" "$TARGET_MOUNT/var/log/velos-install.log" 2>/dev/null || true
    umount -R "$TARGET_MOUNT" 2>/dev/null || true
    if [[ -f /tmp/velos-vtoy-loop.env ]]; then
        source /tmp/velos-vtoy-loop.env
        [[ -n "${LOOP_DEV:-}" ]] && losetup -d "$LOOP_DEV" 2>/dev/null || true
        if [[ "${MOUNTED_BY_US:-false}" == "true" && -n "${VTOY_HOST_MOUNT:-}" ]]; then
            umount "$VTOY_HOST_MOUNT" 2>/dev/null || true
        fi
        rm -f /tmp/velos-vtoy-loop.env
    fi
    report_progress 100 "VelOS 安裝全部完成！您可以重新啟動電腦。"
fi

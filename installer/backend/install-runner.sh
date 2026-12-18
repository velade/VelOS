#!/usr/bin/env bash
set -euo pipefail

export CONFIG_FILE="${1:-/tmp/velos-install.json}"
PHASE="${2:-all}"
export INSTALLER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export REPO_ROOT="$(cd "$INSTALLER_DIR/.." && pwd)"
export LOG_FILE="/tmp/velos-install.log"

if [[ "${VELOS_TEST_MODE:-0}" == "1" ]]; then
    export TARGET_MOUNT="/tmp/velos-test-target"
    TEST_SHIM_DIR="/tmp/velos-test-shims"
    if [[ "$PHASE" != "config" ]]; then
        rm -rf "$TARGET_MOUNT" "$TEST_SHIM_DIR"
    fi
    mkdir -p "$TARGET_MOUNT"/{etc/pacman.d,etc/skel,etc/sudoers.d,usr/lib,var/log,var/cache/dms-greeter,boot/loader/entries}
    mkdir -p "$TEST_SHIM_DIR"
    for cmd in parted sgdisk wipefs mkfs.fat mkfs.ext4 mkfs.btrfs mkfs.exfat mount umount swapon partprobe losetup dd truncate btrfs pacstrap pacman yay genfstab bootctl grub-install mkinitcpio systemctl chpasswd useradd usermod userdel chown locale-gen; do
        cat << SHIMEOF > "$TEST_SHIM_DIR/$cmd"
#!/usr/bin/env bash
echo "[TEST-DRY-RUN] $cmd \$*"
exit 0
SHIMEOF
        chmod +x "$TEST_SHIM_DIR/$cmd"
    done
    cat << 'SHIMEOF' > "$TEST_SHIM_DIR/blkid"
#!/usr/bin/env bash
echo "00000000-0000-0000-0000-000000000000"
SHIMEOF
    chmod +x "$TEST_SHIM_DIR/blkid"
    cat << 'SHIMEOF' > "$TEST_SHIM_DIR/arch-chroot"
#!/usr/bin/env bash
echo "[TEST-DRY-RUN] arch-chroot $*"
exit 0
SHIMEOF
    chmod +x "$TEST_SHIM_DIR/arch-chroot"
    export PATH="$TEST_SHIM_DIR:$PATH"
else
    export TARGET_MOUNT="/mnt"
fi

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
        else
            rc=$?
        fi
        [[ "$rc" -eq 0 ]] && rc=1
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
        if [[ -z "$url" || "$url" == "null" ]]; then
            # 備援方案：若 GitHub API 限流或暫時無法存取，改從 releases/latest 跳轉與 expanded_assets 解析
            local gh_base="https://github.com"
            [[ -n "${GITHUB_MIRROR:-}" ]] && gh_base="${GITHUB_MIRROR%/}/https://github.com"
            local latest_eff tag rel_path
            latest_eff=$(curl -fsSLI --connect-timeout 10 --max-time 20 -o /dev/null -w '%{url_effective}' \
                "${gh_base}/${repo}/releases/latest" 2>/dev/null || true)
            tag="${latest_eff##*/}"
            if [[ -n "$tag" && "$tag" != "latest" ]]; then
                rel_path=$(curl -fsSL --connect-timeout 10 --max-time 30 \
                    "${gh_base}/${repo}/releases/expanded_assets/${tag}" 2>/dev/null \
                    | grep -oE "/${repo}/releases/download/[^\"]+" \
                    | grep -E "$asset_regex" \
                    | head -n1 || true)
                if [[ -n "$rel_path" ]]; then
                    url="https://github.com${rel_path}"
                fi
            fi
        fi

        if [[ -n "$url" && "$url" != "null" ]]; then
            if [[ -n "${GITHUB_MIRROR:-}" && "$url" == https://github.com/* ]]; then
                printf '%s/%s\n' "${GITHUB_MIRROR%/}" "$url"
            else
                printf '%s\n' "$url"
            fi
            return 0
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
INSTALL_WALLPAPERS=$(jq -r '.install_wallpapers // true' "$CONFIG_FILE")
export GITHUB_MIRROR="$(jq -r '.github_mirror // ""' "$CONFIG_FILE")"
export AUR_URL="$(jq -r '.aur_url // "https://aur.archlinux.org"' "$CONFIG_FILE")"

if [[ -z "${VELOS_REMOTE_BRANCH:-}" ]]; then
    if [[ -f "$REPO_ROOT/REMOTE_BRANCH" ]]; then
        VELOS_REMOTE_BRANCH="$(tr -d ' \t\r\n' < "$REPO_ROOT/REMOTE_BRANCH")"
    elif [[ -f "$REPO_ROOT/BUILD_VERSION" && "$(tr -d ' \t\r\n' < "$REPO_ROOT/BUILD_VERSION")" == "test" ]]; then
        VELOS_REMOTE_BRANCH="main"
    else
        VELOS_REMOTE_BRANCH="Stable"
    fi
fi

VELOS_DIRECT_REPO_URL="https://github.com/velade/VelOS.git"
VELOS_DIRECT_ARCHIVE_URL="https://github.com/velade/VelOS/archive/refs/heads/${VELOS_REMOTE_BRANCH}.tar.gz"
_gh_prefix="${GITHUB_MIRROR%/}"
if [[ -n "$_gh_prefix" ]]; then
    VELOS_REMOTE_REPO_URL="${VELOS_REMOTE_REPO_URL:-${_gh_prefix}/${VELOS_DIRECT_REPO_URL}}"
    VELOS_REMOTE_ARCHIVE_URL="${VELOS_REMOTE_ARCHIVE_URL:-${_gh_prefix}/${VELOS_DIRECT_ARCHIVE_URL}}"
else
    VELOS_REMOTE_REPO_URL="${VELOS_REMOTE_REPO_URL:-$VELOS_DIRECT_REPO_URL}"
    VELOS_REMOTE_ARCHIVE_URL="${VELOS_REMOTE_ARCHIVE_URL:-$VELOS_DIRECT_ARCHIVE_URL}"
fi
VELOS_REMOTE_DIR="/tmp/velos-remote-repo"
export VELOS_CONFIGS_DIR="$REPO_ROOT/configs"
export VELOS_PACKAGES_DIR="$REPO_ROOT/packages"

# 偵測當前是否連網（供離線版決定優先走線上或直接回落本地倉庫）
VELOS_HAS_NETWORK="false"
for _net_probe in "https://archlinux.org" "https://tsinghua.edu.cn"; do
    if curl -Is --connect-timeout 3 "$_net_probe" >/dev/null 2>&1; then
        VELOS_HAS_NETWORK="true"
        break
    fi
done
export VELOS_HAS_NETWORK

_select_packages_dir() {
    if [[ -d "$VELOS_REMOTE_DIR/packages/core" ]]; then
        export VELOS_PACKAGES_DIR="$VELOS_REMOTE_DIR/packages"
    elif [[ -d "$REPO_ROOT/packages/core" ]]; then
        echo "[回落] 未於遠端分支取得 packages，回落使用 ISO 本地套件清單。" >&2
        export VELOS_PACKAGES_DIR="$REPO_ROOT/packages"
    else
        echo "錯誤：無法從 ${VELOS_REMOTE_BRANCH} 分支或本地取得套件清單 packages。" >&2
        exit 1
    fi
}

ensure_remote_configs() {
    local quiet="${1:-0}"
    if [[ -d "$REPO_ROOT/configs/system" && -d "$REPO_ROOT/configs/user" ]]; then
        export VELOS_CONFIGS_DIR="$REPO_ROOT/configs"
        export VELOS_PACKAGES_DIR="$REPO_ROOT/packages"
        return 0
    fi

    if [[ -d "$VELOS_REMOTE_DIR/configs/system" && -d "$VELOS_REMOTE_DIR/configs/user" ]]; then
        export VELOS_CONFIGS_DIR="$VELOS_REMOTE_DIR/configs"
        _select_packages_dir
        return 0
    fi

    [[ "$quiet" != "1" ]] && report_progress 2 "正在從 ${VELOS_REMOTE_BRANCH} 分支拉取系統配置與套件清單..."
    rm -rf "$VELOS_REMOTE_DIR"
    mkdir -p "$VELOS_REMOTE_DIR"

    local sparse_dirs=("configs" "packages")
    local tar_wildcards=("*/configs/*" "*/packages/*")

    if command -v git >/dev/null 2>&1; then
        for repo_u in "$VELOS_REMOTE_REPO_URL" "$VELOS_DIRECT_REPO_URL"; do
            rm -rf "$VELOS_REMOTE_DIR"
            mkdir -p "$VELOS_REMOTE_DIR"
            if env GIT_TERMINAL_PROMPT=0 GIT_HTTP_LOW_SPEED_LIMIT=1024 GIT_HTTP_LOW_SPEED_TIME=12 \
                timeout 35 git clone --depth=1 --branch "$VELOS_REMOTE_BRANCH" --single-branch --filter=blob:none --sparse \
                "$repo_u" "$VELOS_REMOTE_DIR"; then
                if env GIT_TERMINAL_PROMPT=0 GIT_HTTP_LOW_SPEED_LIMIT=1024 GIT_HTTP_LOW_SPEED_TIME=12 \
                    timeout 25 git -C "$VELOS_REMOTE_DIR" sparse-checkout set "${sparse_dirs[@]}"; then
                    if [[ -d "$VELOS_REMOTE_DIR/configs/system" && -d "$VELOS_REMOTE_DIR/configs/user" ]]; then
                        export VELOS_CONFIGS_DIR="$VELOS_REMOTE_DIR/configs"
                        _select_packages_dir
                        return 0
                    fi
                fi
            fi
        done
    fi

    echo "[備援] 改用歸檔壓縮包拉取 ${VELOS_REMOTE_BRANCH} 分支配置與套件清單..." >&2
    rm -rf "$VELOS_REMOTE_DIR"
    mkdir -p "$VELOS_REMOTE_DIR"
    local archive_tmp="/tmp/velos-stable-configs.tar.gz"
    local dl_ok="false"
    for arch_u in "$VELOS_REMOTE_ARCHIVE_URL" "$VELOS_DIRECT_ARCHIVE_URL"; do
        if curl -fL --connect-timeout 15 --speed-time 25 --speed-limit 1024 "$arch_u" -o "$archive_tmp"; then
            dl_ok="true"
            break
        fi
    done
    if [[ "$dl_ok" != "true" ]]; then
        retry_cmd curl -fL --connect-timeout 15 --speed-time 30 --speed-limit 1024 \
            "$VELOS_DIRECT_ARCHIVE_URL" -o "$archive_tmp"
    fi
    tar -xzf "$archive_tmp" -C "$VELOS_REMOTE_DIR" --strip-components=1 --wildcards "${tar_wildcards[@]}"
    rm -f "$archive_tmp"

    if [[ ! -d "$VELOS_REMOTE_DIR/configs/system" || ! -d "$VELOS_REMOTE_DIR/configs/user" ]]; then
        echo "錯誤：無法從 ${VELOS_REMOTE_BRANCH} 分支取得系統配置檔案。" >&2
        exit 1
    fi

    export VELOS_CONFIGS_DIR="$VELOS_REMOTE_DIR/configs"
    _select_packages_dir
}

REMOTE_FETCH_PID=""
if [[ ! -d "$REPO_ROOT/configs/system" || ! -d "$REPO_ROOT/configs/user" ]]; then
    export VELOS_CONFIGS_DIR="$VELOS_REMOTE_DIR/configs"
    # 所有模式在執行前先同步拉取 configs 與 packages（02-base.sh 需優先使用遠端 packages，失敗時自動回落本地 ISO）
    ensure_remote_configs 0
fi

case "$PHASE" in
    base)
        MODULES=("01-disk.sh" "02-base.sh")
        [[ "$INSTALL_MODE" == "usb_ventoy" && "$USB_INSTALL_SYS" == "false" ]] && MODULES=("01-disk.sh")
        ;;
    config)
        MODULES=("03-system-config.sh" "04-desktop.sh" "05-user-config.sh" "06-post-install.sh" "07-optional.sh")
        [[ "$INSTALL_MODE" == "usb_ventoy" && "$USB_INSTALL_SYS" == "false" ]] && MODULES=()
        ;;
    *)
        MODULES=("01-disk.sh" "02-base.sh" "03-system-config.sh" "04-desktop.sh" "05-user-config.sh" "06-post-install.sh" "07-optional.sh")
        [[ "$INSTALL_MODE" == "usb_ventoy" && "$USB_INSTALL_SYS" == "false" ]] && MODULES=("01-disk.sh")
        ;;
esac

for mod in "${MODULES[@]}"; do
    if [[ "$mod" == "03-system-config.sh" && -n "$REMOTE_FETCH_PID" ]]; then
        if ! wait "$REMOTE_FETCH_PID"; then
            cat /tmp/velos-remote-fetch.log >&2 || true
            exit 1
        fi
        REMOTE_FETCH_PID=""
    fi
    MOD_PATH="$INSTALLER_DIR/backend/modules/$mod"
    if [[ -f "$MOD_PATH" ]]; then
        echo "==> 執行模組: $mod"
        bash "$MOD_PATH"
    fi
done

if [[ -n "$REMOTE_FETCH_PID" ]]; then
    if kill -0 "$REMOTE_FETCH_PID" 2>/dev/null; then
        report_progress 48 "正在等待系統配置自 GitHub (${VELOS_REMOTE_BRANCH}) 同步完成..."
    fi
    if ! wait "$REMOTE_FETCH_PID"; then
        cat /tmp/velos-remote-fetch.log >&2 || true
        exit 1
    fi
fi

if [[ "$PHASE" != "base" ]]; then
    if grep -q "\[velos-offline\]" "$TARGET_MOUNT/etc/pacman.conf" 2>/dev/null; then
        sed -i '/\[velos-offline\]/,+2d' "$TARGET_MOUNT/etc/pacman.conf"
        rm -rf "$TARGET_MOUNT/opt/velos-offline-repo"
    fi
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

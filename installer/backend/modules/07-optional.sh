#!/usr/bin/env bash
set -euo pipefail

OPT_SELECTED=$(jq -r '(.optional_components // [])[]' "$CONFIG_FILE" 2>/dev/null || true)
if [[ -z "$OPT_SELECTED" ]]; then
    echo "未選擇任何可選組件，略過。"
    exit 0
fi

report_progress 93 "正在從 GitHub 下載與部署可選組件..."

OPT_DIR="$REPO_ROOT/optional-components"
if [[ ! -f "$OPT_DIR/manifest.json" ]]; then
    OPT_REMOTE_DIR="/tmp/velos-optional-components"
    rm -rf "$OPT_REMOTE_DIR"
    mkdir -p "$OPT_REMOTE_DIR"

    VELOS_REMOTE_REPO_URL="${VELOS_REMOTE_REPO_URL:-https://github.com/velade/VelOS.git}"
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
    VELOS_REMOTE_ARCHIVE_URL="${VELOS_REMOTE_ARCHIVE_URL:-$VELOS_DIRECT_ARCHIVE_URL}"
    if [[ -n "${GITHUB_MIRROR:-}" ]]; then
        GITHUB_MIRROR="${GITHUB_MIRROR%/}/"
        VELOS_REMOTE_REPO_URL="${GITHUB_MIRROR}${VELOS_DIRECT_REPO_URL}"
        VELOS_REMOTE_ARCHIVE_URL="${GITHUB_MIRROR}${VELOS_DIRECT_ARCHIVE_URL}"
    fi

    FETCHED="false"
    if command -v git >/dev/null 2>&1; then
        for repo_u in "$VELOS_REMOTE_REPO_URL" "$VELOS_DIRECT_REPO_URL"; do
            rm -rf "$OPT_REMOTE_DIR"
            mkdir -p "$OPT_REMOTE_DIR"
            if env GIT_TERMINAL_PROMPT=0 GIT_HTTP_LOW_SPEED_LIMIT=1024 GIT_HTTP_LOW_SPEED_TIME=12 \
                timeout 35 git clone --depth=1 --branch "$VELOS_REMOTE_BRANCH" --single-branch --filter=blob:none --sparse \
                "$repo_u" "$OPT_REMOTE_DIR" \
                && env GIT_TERMINAL_PROMPT=0 GIT_HTTP_LOW_SPEED_LIMIT=1024 GIT_HTTP_LOW_SPEED_TIME=12 \
                timeout 25 git -C "$OPT_REMOTE_DIR" sparse-checkout set optional-components \
                && [[ -f "$OPT_REMOTE_DIR/optional-components/manifest.json" ]]; then
                OPT_DIR="$OPT_REMOTE_DIR/optional-components"
                FETCHED="true"
                break
            fi
        done
    fi

    if [[ "$FETCHED" != "true" ]]; then
        rm -rf "$OPT_REMOTE_DIR"
        mkdir -p "$OPT_REMOTE_DIR"
        OPT_TAR="/tmp/velos-optional-components.tar.gz"
        dl_ok="false"
        for arch_u in "$VELOS_REMOTE_ARCHIVE_URL" "$VELOS_DIRECT_ARCHIVE_URL"; do
            if curl -fL --connect-timeout 15 --speed-time 25 --speed-limit 1024 "$arch_u" -o "$OPT_TAR"; then
                dl_ok="true"
                break
            fi
        done
        if [[ "$dl_ok" != "true" ]]; then
            retry_cmd curl -fL --connect-timeout 15 --speed-time 30 --speed-limit 1024 \
                "$VELOS_DIRECT_ARCHIVE_URL" -o "$OPT_TAR"
        fi
        tar -xzf "$OPT_TAR" -C "$OPT_REMOTE_DIR" --strip-components=1 --wildcards "*/optional-components/*"
        rm -f "$OPT_TAR"
        OPT_DIR="$OPT_REMOTE_DIR/optional-components"
    fi
fi

if [[ ! -f "$OPT_DIR/manifest.json" ]]; then
    echo "[警告] 找不到 optional-components/manifest.json，略過可選組件安裝。" >&2
    exit 0
fi

INSTALL_MODE=$(jq -r '.install_mode // "local"' "$CONFIG_FILE")
TARGET_USER=$(jq -r '.username // ""' "$CONFIG_FILE")
REPLACE_PKGS=()
PACMAN_PKGS=()
AUR_PKGS=()
SELECTED_IDS=()

while IFS= read -r cid; do
    [[ -z "$cid" ]] && continue
    SELECTED_IDS+=("$cid")

    while IFS= read -r rpkg; do
        [[ -n "$rpkg" ]] && REPLACE_PKGS+=("$rpkg")
    done < <(jq -r --arg id "$cid" '.components[] | select(.id == $id) | (.replace_packages // [])[]' "$OPT_DIR/manifest.json")

    while IFS= read -r pkg; do
        [[ -n "$pkg" ]] && PACMAN_PKGS+=("$pkg")
    done < <(jq -r --arg id "$cid" '.components[] | select(.id == $id) | (.packages // [])[]' "$OPT_DIR/manifest.json")

    while IFS= read -r apkg; do
        [[ -n "$apkg" ]] && AUR_PKGS+=("$apkg")
    done < <(jq -r --arg id "$cid" '.components[] | select(.id == $id) | (.aur // [])[]' "$OPT_DIR/manifest.json")
done <<< "$OPT_SELECTED"

# 1. 移除欲替換的預裝套件（允許覆蓋預裝：將 XXX 替換為 XXX）
if [[ ${#REPLACE_PKGS[@]} -gt 0 ]]; then
    TO_REMOVE=()
    for rpkg in "${REPLACE_PKGS[@]}"; do
        if arch-chroot "$TARGET_MOUNT" pacman -Qi "$rpkg" >/dev/null 2>&1; then
            TO_REMOVE+=("$rpkg")
        fi
    done
    if [[ ${#TO_REMOVE[@]} -gt 0 ]]; then
        echo "==> 移除預裝套件以進行替換：${TO_REMOVE[*]}"
        arch-chroot "$TARGET_MOUNT" pacman -Rdd --noconfirm "${TO_REMOVE[@]}"
    fi
fi

# 2. 安裝官方倉庫套件與依賴
if [[ ${#PACMAN_PKGS[@]} -gt 0 ]]; then
    echo "==> 安裝可選官方套件：${PACMAN_PKGS[*]}"
    retry_cmd arch-chroot "$TARGET_MOUNT" pacman -S --noconfirm --needed "${PACMAN_PKGS[@]}"
fi

# 3. 安裝 AUR 套件與依賴（配置臨時 NOPASSWD 避免 yay 在無 TTY chroot 內卡在 sudo 密碼提示）
BUILD_USER="$TARGET_USER"
TEMP_BUILDER="false"
TEMP_SUDOERS="$TARGET_MOUNT/etc/sudoers.d/99-velos-opt-nopasswd"
cleanup_opt_builder() {
    rm -f "$TEMP_SUDOERS" 2>/dev/null || true
    if [[ "$TEMP_BUILDER" == "true" ]]; then
        arch-chroot "$TARGET_MOUNT" userdel -r "$BUILD_USER" 2>/dev/null || true
    fi
}
trap cleanup_opt_builder EXIT

if [[ ${#AUR_PKGS[@]} -gt 0 ]]; then
    echo "==> 安裝可選 AUR 套件：${AUR_PKGS[*]}"
    if [[ "$INSTALL_MODE" == "oem" || -z "$BUILD_USER" ]] || ! arch-chroot "$TARGET_MOUNT" id "$BUILD_USER" >/dev/null 2>&1; then
        BUILD_USER="_velos_opt_builder"
        TEMP_BUILDER="true"
        arch-chroot "$TARGET_MOUNT" useradd -m -s /bin/bash "$BUILD_USER"
    fi
    echo "${BUILD_USER} ALL=(ALL) NOPASSWD: ALL" > "$TEMP_SUDOERS"
    chmod 440 "$TEMP_SUDOERS"
    retry_cmd arch-chroot "$TARGET_MOUNT" su - "$BUILD_USER" -c \
        "yay -S --noconfirm --needed --answerdiff None --answerclean None --answeredit None --answerupgrade None --batchinstall ${AUR_PKGS[*]}" < /dev/null
fi

_expand_user_placeholders() {
    local base_dir="$1"
    local user_name="$2"
    find "$base_dir" -type f \( -name "*.conf" -o -name "*.json" -o -name "*.jsonc" -o -name "*.kdl" -o -name "*.toml" -o -name "*.zsh*" -o -name "*.ini" -o -name "*.sh" -o -name "*.qml" -o -name "*.desktop" -o -name "*.theme" -o -name "keyfile" \) \
        -exec sed -i -E "s|__VELOS_USER__|${user_name}|g" {} + 2>/dev/null || true
    python3 - "$base_dir" "$user_name" << 'PYEOF'
import os, re, sys
from pathlib import Path

base_path = Path(sys.argv[1])
target_user = sys.argv[2]

for root_dir, dirs, files in os.walk(base_path):
    for name in dirs + files:
        p = Path(root_dir) / name
        if p.is_symlink():
            tgt = os.readlink(p)
            new_tgt = re.sub(r"^/home/[^/]+", f"/home/{target_user}", tgt).replace("__VELOS_USER__", target_user)
            if new_tgt != tgt:
                p.unlink()
                p.symlink_to(new_tgt)
PYEOF
}

# 4. 套用每個可選組件的系統／使用者配置（覆蓋預裝，並同步寫入 /etc/skel 支援日後新建使用者）
for cid in "${SELECTED_IDS[@]}"; do
    COMP_DIR="$OPT_DIR/$cid"
    if [[ -d "$COMP_DIR/configs/system" ]]; then
        echo "==> 套用可選組件系統配置：$cid"
        rsync -a "$COMP_DIR/configs/system/" "$TARGET_MOUNT/"
    fi
    if [[ -d "$COMP_DIR/configs/user" ]]; then
        echo "==> 套用可選組件使用者配置（含 /etc/skel）：$cid"
        rsync -a "$COMP_DIR/configs/user/" "$TARGET_MOUNT/etc/skel/"
        _expand_user_placeholders "$TARGET_MOUNT/etc/skel" "__VELOS_USER__"

        if [[ "$INSTALL_MODE" != "oem" && -n "$TARGET_USER" && -d "$TARGET_MOUNT/home/$TARGET_USER" ]]; then
            rsync -a "$COMP_DIR/configs/user/" "$TARGET_MOUNT/home/$TARGET_USER/"
            _expand_user_placeholders "$TARGET_MOUNT/home/$TARGET_USER" "$TARGET_USER"
            arch-chroot "$TARGET_MOUNT" chown -R "${TARGET_USER}:${TARGET_USER}" "/home/${TARGET_USER}"
        fi
    fi

    sc=$(jq -r --arg id "$cid" '.components[] | select(.id == $id) | (.script // "")' "$OPT_DIR/manifest.json")
    if [[ -n "$sc" && -f "$OPT_DIR/$sc" ]]; then
        echo "==> 執行可選組件腳本：$sc"
        OPT_COMP_DIR="$COMP_DIR" TARGET_MOUNT="$TARGET_MOUNT" TARGET_USER="$TARGET_USER" INSTALL_MODE="$INSTALL_MODE" CONFIG_FILE="$CONFIG_FILE" \
            bash "$OPT_DIR/$sc"
    fi
done

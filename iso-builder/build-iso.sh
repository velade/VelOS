#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
   echo "錯誤：mkarchiso 必須使用 root 權限執行，請使用 sudo ./iso-builder/build-iso.sh [--release] [--offline]"
   exit 1
fi

RELEASE_MODE=false
OFFLINE_MODE=false
for arg in "$@"; do
    case "$arg" in
        --release) RELEASE_MODE=true ;;
        --offline) OFFLINE_MODE=true ;;
    esac
done

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROFILE_DIR="$REPO_ROOT/iso-builder/profile"
WORK_DIR="$REPO_ROOT/.build-work"
OUT_DIR="$REPO_ROOT/out"
TARGET_OPT="$PROFILE_DIR/airootfs/opt/velos-installer"
if [[ "$RELEASE_MODE" == "true" ]]; then
    BUILD_VER="${BUILD_VER:-$(date +'%Y.%m.%d-%H%M')}"
else
    BUILD_VER="${BUILD_VER:-test}"
fi
if [[ "$OFFLINE_MODE" == "true" && "$BUILD_VER" != *offline* ]]; then
    BUILD_VER="${BUILD_VER}-offline"
fi

echo "==> 1. 清理舊的建置暫存、舊輸出與同步目錄 (版本: $BUILD_VER | 正式發布模式: $RELEASE_MODE | 離線安裝模式: $OFFLINE_MODE)..."
rm -rf "$WORK_DIR" "$TARGET_OPT" "$PROFILE_DIR/airootfs/usr/share/icons/Bibata-Material-Deep-Blue" "$OUT_DIR"/*
mkdir -p "$TARGET_OPT" "$OUT_DIR" "$PROFILE_DIR/airootfs/etc"

echo "==> 2. 同步最新 installer 與 packages（作為本地回落備援）至 ISO 映像內..."
cp -r "$REPO_ROOT/installer" "$TARGET_OPT/"
cp -r "$REPO_ROOT/packages" "$TARGET_OPT/"
if [[ -d "/usr/share/icons/Bibata-Material-Deep-Blue" ]]; then
    mkdir -p "$PROFILE_DIR/airootfs/usr/share/icons"
    cp -r "/usr/share/icons/Bibata-Material-Deep-Blue" "$PROFILE_DIR/airootfs/usr/share/icons/"
fi
if [[ -f "$REPO_ROOT/configs/ventoy/PingFangTC-Regular.otf" ]]; then
    mkdir -p "$PROFILE_DIR/airootfs/usr/share/fonts/PingFang"
    cp -f "$REPO_ROOT/configs/ventoy/PingFangTC-Regular.otf" "$PROFILE_DIR/airootfs/usr/share/fonts/PingFang/"
fi
echo "$BUILD_VER" > "$TARGET_OPT/BUILD_VERSION"
echo "$BUILD_VER" > "$PROFILE_DIR/airootfs/etc/velos-build-version"
if [[ "$RELEASE_MODE" == "true" ]]; then
    echo "Stable" > "$TARGET_OPT/REMOTE_BRANCH"
else
    echo "main" > "$TARGET_OPT/REMOTE_BRANCH"
fi

if [[ "$OFFLINE_MODE" == "true" ]]; then
    echo "==> [離線安裝模式] 打包 configs、optional-components、local-repo (AUR) 與官方離線套件倉庫..."
    echo "1" > "$TARGET_OPT/OFFLINE_MODE"
    cp -r "$REPO_ROOT/configs" "$TARGET_OPT/"
    cp -r "$REPO_ROOT/optional-components" "$TARGET_OPT/"

    echo "==> [離線安裝模式] 自動執行 build-test-repo.sh --include-optional 以建置／更新所有核心與可選組件 AUR 套件（含依賴）..."
    if [[ -n "${SUDO_USER:-}" && "$SUDO_USER" != "root" ]]; then
        su - "$SUDO_USER" -c "cd '$REPO_ROOT' && bash '$REPO_ROOT/scripts/build-test-repo.sh' --include-optional"
    else
        echo "[警告] 目前為純 root 環境且無 SUDO_USER，略過呼叫 makepkg/yay；將直接沿用既有 local-repo。" >&2
    fi

    if [[ -d "$REPO_ROOT/local-repo" ]] && ls "$REPO_ROOT/local-repo/"*.pkg.tar.zst >/dev/null 2>&1; then
        cp -r "$REPO_ROOT/local-repo" "$TARGET_OPT/"
    else
        echo "[錯誤] 離線安裝模式缺少 local-repo/*.pkg.tar.zst，中止打包。" >&2
        exit 1
    fi

    OFFLINE_REPO="$TARGET_OPT/offline-repo"
    mkdir -p "$OFFLINE_REPO"
    mapfile -t OFFLINE_TOP_PKGS < <(
        {
            printf '%s\n' linux linux-headers linux-firmware base-devel networkmanager zsh git intel-ucode amd-ucode mesa cage pyside6 qt6-svg
            grep -hvE '^\s*#|^\s*$' \
                "$REPO_ROOT/packages/core/base.txt" \
                "$REPO_ROOT/packages/core/desktop.txt" \
                "$REPO_ROOT/packages/bootloaders/"*.txt \
                "$REPO_ROOT/packages/drivers/"*.txt 2>/dev/null || true
            if [[ -f "$REPO_ROOT/optional-components/manifest.json" ]]; then
                jq -r '.components[] | (.packages // [])[]' "$REPO_ROOT/optional-components/manifest.json" 2>/dev/null || true
            fi
        } | sed '/^\s*$/d' | sort -u
    )
    echo "==> [離線安裝模式] 正在遞迴解析 ${#OFFLINE_TOP_PKGS[@]} 項頂級套件的官方依賴樹..."
    mapfile -t OFFLINE_PKGS < <(
        {
            for pkg in "${OFFLINE_TOP_PKGS[@]}"; do
                pactree -u -s "$pkg" 2>/dev/null || pactree -u "$pkg" 2>/dev/null || echo "$pkg"
            done
        } | sed 's/[<>=].*//' | sed '/^\s*$/d' | sort -u | comm -23 - <(pacman -Qmq 2>/dev/null | sort -u)
    )
    echo "==> [離線安裝模式] 正在下載/快取官方套件至 offline-repo/（含遞迴依賴共 ${#OFFLINE_PKGS[@]} 項）..."
    pacman -Sw --noconfirm --needed --cachedir "$OFFLINE_REPO" "${OFFLINE_PKGS[@]}" || true
    if ls "$OFFLINE_REPO/"*.pkg.tar.zst >/dev/null 2>&1; then
        repo-add "$OFFLINE_REPO/velos-offline.db.tar.gz" "$OFFLINE_REPO/"*.pkg.tar.zst
    else
        echo "[錯誤] offline-repo 未取得任何官方套件，中止離線打包。" >&2
        exit 1
    fi
elif [[ "$RELEASE_MODE" == "false" && -d "$REPO_ROOT/local-repo" ]] && ls "$REPO_ROOT/local-repo/"*.pkg.tar.zst >/dev/null 2>&1; then
    echo "==> [測試模式] 附帶 local-repo 避免觸發 AUR Rate Limit..."
    cp -r "$REPO_ROOT/local-repo" "$TARGET_OPT/"
else
    echo "==> [純淨網路模式] 不附帶本地套件倉，安裝時全數拉取線上最新套件..."
fi

chmod +x "$TARGET_OPT/installer/main.py"
chmod +x "$TARGET_OPT/installer/backend/install-runner.sh" 2>/dev/null || true
chmod +x "$TARGET_OPT/installer/backend/modules/"*.sh 2>/dev/null || true

if [[ "$OFFLINE_MODE" == "true" ]]; then
    sed -i 's/^iso_name=.*/iso_name="velos-offline"/' "$PROFILE_DIR/profiledef.sh"
else
    sed -i 's/^iso_name=.*/iso_name="velos"/' "$PROFILE_DIR/profiledef.sh"
fi
sed -i "s/^iso_label=.*/iso_label=\"VELOS_$(date +%Y%m%d)\"/" "$PROFILE_DIR/profiledef.sh"
sed -i "s/^iso_version=.*/iso_version=\"${BUILD_VER}\"/" "$PROFILE_DIR/profiledef.sh"

echo "==> 3. 開始呼叫 mkarchiso 打包 ISO..."
mkarchiso -v -w "$WORK_DIR" -o "$OUT_DIR" "$PROFILE_DIR"

echo "==> 4. 清理工作目錄並同步輸出全平台 Portable Creator 套件至 out/..."
rm -rf "$WORK_DIR"
bash "$REPO_ROOT/scripts/build-portable-app.sh" "$BUILD_VER"
if [[ -n "${SUDO_UID:-}" && -n "${SUDO_GID:-}" ]]; then
    chown -R "${SUDO_UID}:${SUDO_GID}" "$OUT_DIR"
fi

echo "==> 打包完成！ISO 檔案位於: $OUT_DIR/ (版本: $BUILD_VER)"
ls -lh "$OUT_DIR"/*.iso

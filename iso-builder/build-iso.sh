#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
   echo "錯誤：mkarchiso 必須使用 root 權限執行，請使用 sudo ./iso-builder/build-iso.sh [--release]"
   exit 1
fi

RELEASE_MODE=false
[[ "${1:-}" == "--release" ]] && RELEASE_MODE=true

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

echo "==> 1. 清理舊的建置暫存、舊輸出與同步目錄 (版本: $BUILD_VER | 正式發布模式: $RELEASE_MODE)..."
rm -rf "$WORK_DIR" "$TARGET_OPT" "$PROFILE_DIR/airootfs/usr/share/icons/Bibata-Material-Deep-Blue" "$OUT_DIR"/*
mkdir -p "$TARGET_OPT" "$OUT_DIR" "$PROFILE_DIR/airootfs/etc"

echo "==> 2. 同步最新 installer 與 packages 至 ISO 映像內（configs 與 optional-assets 將於安裝時從 Stable 分支拉取）..."
cp -r "$REPO_ROOT/installer" "$TARGET_OPT/"
cp -r "$REPO_ROOT/packages" "$TARGET_OPT/"
if [[ -d "/usr/share/icons/Bibata-Material-Deep-Blue" ]]; then
    mkdir -p "$PROFILE_DIR/airootfs/usr/share/icons"
    cp -r "/usr/share/icons/Bibata-Material-Deep-Blue" "$PROFILE_DIR/airootfs/usr/share/icons/"
fi
echo "$BUILD_VER" > "$TARGET_OPT/BUILD_VERSION"
echo "$BUILD_VER" > "$PROFILE_DIR/airootfs/etc/velos-build-version"
if [[ "$RELEASE_MODE" == "true" ]]; then
    echo "Stable" > "$TARGET_OPT/REMOTE_BRANCH"
else
    echo "main" > "$TARGET_OPT/REMOTE_BRANCH"
fi

if [[ "$RELEASE_MODE" == "false" && -d "$REPO_ROOT/local-repo" ]] && ls "$REPO_ROOT/local-repo/"*.pkg.tar.zst >/dev/null 2>&1; then
    echo "==> [測試模式] 附帶 local-repo 避免觸發 AUR Rate Limit..."
    cp -r "$REPO_ROOT/local-repo" "$TARGET_OPT/"
else
    echo "==> [純淨網路模式] 不附帶本地套件倉，安裝時全數拉取線上最新套件..."
fi

chmod +x "$TARGET_OPT/installer/main.py"
chmod +x "$TARGET_OPT/installer/backend/install-runner.sh" 2>/dev/null || true
chmod +x "$TARGET_OPT/installer/backend/modules/"*.sh 2>/dev/null || true

sed -i 's/^iso_name=.*/iso_name="velos"/' "$PROFILE_DIR/profiledef.sh"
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

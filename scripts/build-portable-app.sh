#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_VER="${1:-$(date +'%Y.%m.%d-%H%M')}"
OUT_DIR="$REPO_ROOT/out"
STAGE_DIR="$REPO_ROOT/.build-portable-app/VelOS-Desktop-Installer"

rm -rf "$REPO_ROOT/.build-portable-app"
mkdir -p "$STAGE_DIR" "$OUT_DIR"

cp -r "$REPO_ROOT/tools/portable-creator/"* "$STAGE_DIR/"
cp -r "$REPO_ROOT/installer" "$STAGE_DIR/"
cp -r "$REPO_ROOT/packages" "$STAGE_DIR/"
cp -r "$REPO_ROOT/configs" "$STAGE_DIR/"
echo "$BUILD_VER" > "$STAGE_DIR/BUILD_VERSION"
chmod -R a+rX "$STAGE_DIR"
chmod +x "$STAGE_DIR/app.py" "$STAGE_DIR/launch-linux.sh"

ARCHIVE_BASE="$OUT_DIR/VelOS-Desktop-Installer-${BUILD_VER}"
if command -v zip >/dev/null 2>&1; then
    (cd "$REPO_ROOT/.build-portable-app" && zip -qr "${ARCHIVE_BASE}.zip" "VelOS-Desktop-Installer")
else
    python3 -m zipfile -c "${ARCHIVE_BASE}.zip" "$STAGE_DIR"
fi

rm -rf "$REPO_ROOT/.build-portable-app"
if [[ -n "${SUDO_UID:-}" && -n "${SUDO_GID:-}" ]]; then
    chown -R "${SUDO_UID}:${SUDO_GID}" "$OUT_DIR"
fi
echo "==> 已輸出全平台桌面製作工具："
ls -lh "${ARCHIVE_BASE}.zip"

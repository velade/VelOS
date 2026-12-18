#!/usr/bin/env bash
set -euo pipefail

arch-chroot "$TARGET_MOUNT" systemctl enable docker.service 2>/dev/null || true
if [[ "$INSTALL_MODE" != "oem" && -n "${TARGET_USER:-}" ]] && arch-chroot "$TARGET_MOUNT" id "$TARGET_USER" >/dev/null 2>&1; then
    arch-chroot "$TARGET_MOUNT" usermod -aG docker "$TARGET_USER" 2>/dev/null || true
fi

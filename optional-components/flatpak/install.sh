#!/usr/bin/env bash
set -euo pipefail

# Enable Flathub remote inside the target system if flatpak is installed
if arch-chroot "$TARGET_MOUNT" command -v flatpak >/dev/null 2>&1; then
    arch-chroot "$TARGET_MOUNT" flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
fi

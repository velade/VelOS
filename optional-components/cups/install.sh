#!/usr/bin/env bash
set -euo pipefail

arch-chroot "$TARGET_MOUNT" systemctl enable cups.service 2>/dev/null || true

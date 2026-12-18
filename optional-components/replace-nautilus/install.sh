#!/usr/bin/env bash
set -euo pipefail

_replace_dock_pin() {
    local base_home="$1" old_id="$2" new_id="$3"
    for sfile in \
        "$base_home/.local/state/session.json" \
        "$base_home/.local/state/DankMaterialShell/session.json" \
        "$base_home/.local/state/dms/session.json"; do
        if [[ -f "$sfile" ]]; then
            jq --arg o "$old_id" --arg n "$new_id" '
                if (.dockPins? | has("dock")) then
                    .dockPins.dock |= map(if . == $o then $n else . end)
                else . end
            ' "$sfile" > "${sfile}.tmp" && mv "${sfile}.tmp" "$sfile"
        fi
    done
}

_replace_dock_pin "$TARGET_MOUNT/etc/skel" "dev.duxlabs.files" "org.gnome.Nautilus"
if [[ "$INSTALL_MODE" != "oem" && -n "${TARGET_USER:-}" && -d "$TARGET_MOUNT/home/$TARGET_USER" ]]; then
    _replace_dock_pin "$TARGET_MOUNT/home/$TARGET_USER" "dev.duxlabs.files" "org.gnome.Nautilus"
    arch-chroot "$TARGET_MOUNT" chown -R "${TARGET_USER}:${TARGET_USER}" "/home/${TARGET_USER}/.local/state" 2>/dev/null || true
fi

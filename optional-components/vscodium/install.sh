#!/usr/bin/env bash
set -euo pipefail

_pin_app_to_dock() {
    local base_home="$1"
    local app_id="$2"
    for sfile in \
        "$base_home/.local/state/session.json" \
        "$base_home/.local/state/DankMaterialShell/session.json" \
        "$base_home/.local/state/dms/session.json"; do
        if [[ -f "$sfile" ]]; then
            # 依 host 順序置於 google-chrome 之後（且在 wechat / youtube 之前）
            jq --arg app "$app_id" '
                if (.dockPins? | has("dock")) then
                    .dockPins.dock |= (
                        map(select(. != $app)) |
                        (index("wechat") // index("youtube")) as $pos |
                        if $pos != null then
                            .[0:$pos] + [$app] + .[$pos:]
                        else
                            . + [$app]
                        end
                    )
                else . end
            ' "$sfile" > "${sfile}.tmp" && mv "${sfile}.tmp" "$sfile"
        fi
    done
}

_pin_app_to_dock "$TARGET_MOUNT/etc/skel" "codium"
if [[ "$INSTALL_MODE" != "oem" && -n "${TARGET_USER:-}" && -d "$TARGET_MOUNT/home/$TARGET_USER" ]]; then
    _pin_app_to_dock "$TARGET_MOUNT/home/$TARGET_USER" "codium"
    arch-chroot "$TARGET_MOUNT" chown -R "${TARGET_USER}:${TARGET_USER}" "/home/${TARGET_USER}/.local/state" 2>/dev/null || true
fi

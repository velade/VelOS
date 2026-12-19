if [[ -z $DISPLAY && -z $WAYLAND_DISPLAY && $(tty) == /dev/tty1 ]]; then
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    mkdir -p "$XDG_RUNTIME_DIR" && chmod 700 "$XDG_RUNTIME_DIR"

    export LIBSEAT_BACKEND=seatd
    export WLR_LIBINPUT_NO_DEVICES=1
    export WLR_NO_HARDWARE_CURSORS=1
    export XCURSOR_THEME=Bibata-Material-Deep-Blue
    export XCURSOR_SIZE=24
    export QT_QPA_PLATFORM=wayland
    export QT_WAYLAND_DISABLE_WINDOWDECORATION=1

    # Wait briefly for seatd socket to avoid racing seatd.service on fast NVMe boots
    if [[ "$LIBSEAT_BACKEND" == "seatd" && ! -S /run/seatd.sock ]]; then
        for _ in {1..50}; do
            [[ -S /run/seatd.sock ]] && break
            sleep 0.1
        done
    fi

    LOG_FILE="/tmp/velos-gui.log"

    run_gui_hw() {
        VELOS_LIVE_ISO=1 cage -s -- python3 /opt/velos-installer/installer/main.py > "$LOG_FILE" 2>&1
    }

    run_gui_sw() {
        env \
            WLR_RENDERER=pixman \
            WLR_NO_HARDWARE_CURSORS=1 \
            WLR_DRM_NO_MODIFIERS=1 \
            LIBGL_ALWAYS_SOFTWARE=1 \
            QT_QUICK_BACKEND=software \
            QTWEBENGINE_CHROMIUM_FLAGS="--disable-gpu --disable-gpu-compositing" \
            VELOS_LIVE_ISO=1 cage -s -- python3 /opt/velos-installer/installer/main.py > "$LOG_FILE" 2>&1
    }

    use_sw=0
    if grep -qw nomodeset /proc/cmdline 2>/dev/null; then
        use_sw=1
    fi

    # NVIDIA GPUs (especially RTX 50-series / Blackwell) without either the proprietary
    # nvidia module or an explicitly enabled nouveau module should go straight to safe
    # software rendering on the Live ISO.
    if [[ $use_sw -eq 0 && ! -d /sys/module/nvidia && ! -d /sys/module/nouveau ]]; then
        for vendor_file in /sys/bus/pci/devices/*/vendor(N); do
            if [[ "$(cat "$vendor_file" 2>/dev/null)" == "0x10de" ]]; then
                use_sw=1
                break
            fi
        done
    fi

    # If only a generic framebuffer (simpledrm / efifb / vesafb) is active, use software rendering.
    if [[ $use_sw -eq 0 ]]; then
        has_real_drm=0
        for card in /sys/class/drm/card[0-9]*(N); do
            [[ -L "$card/device/driver" ]] || continue
            drv=$(basename "$(readlink -f "$card/device/driver" 2>/dev/null)")
            case "$drv" in
                simple-framebuffer|simpledrm|efifb|vesafb) ;;
                *) has_real_drm=1; break ;;
            esac
        done
        if [[ $has_real_drm -eq 0 ]]; then
            use_sw=1
        fi
    fi

    rc=0
    if [[ $use_sw -eq 1 ]]; then
        run_gui_sw
        rc=$?
    else
        run_gui_hw
        rc=$?
        if [[ $rc -ne 0 ]]; then
            echo ""
            echo "[VelOS] Hardware rendering failed (exit $rc). Retrying with safe software rendering..."
            run_gui_sw
            rc=$?
        fi
    fi

    if [[ $rc -ne 0 ]]; then
        echo ""
        echo "============================================================"
        echo "  [VelOS] Graphical installer failed to start (exit $rc)."
        echo "  Full log: $LOG_FILE"
        echo "  Last 25 lines of log:"
        echo "------------------------------------------------------------"
        tail -n 25 "$LOG_FILE" 2>/dev/null || true
        echo "------------------------------------------------------------"
        echo "  Dropping to root shell."
        echo "  Tip: try rebooting into 'Safe Graphics Mode' from the boot menu."
        echo "============================================================"
        echo ""
    fi
fi

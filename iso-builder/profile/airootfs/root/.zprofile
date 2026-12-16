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

    while true; do
        VELOS_LIVE_ISO=1 cage -s -- python3 /opt/velos-installer/installer/main.py > /tmp/velos-gui.log 2>&1 || true
        sleep 1
    done
fi

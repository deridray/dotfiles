#!/usr/bin/env bash
# Run independently so a shell reload cannot interrupt the session locker.
set -o pipefail

report() {
    notify-send -u critical "Power menu" "$1" || printf '%s\n' "$1" >&2
}

case "${1:-}" in
    lock|suspend)
        export QS_LOCK_ACTION="$1"
        # Keep one locker per session, including concurrent idle and key events.
        display=${WAYLAND_DISPLAY:-default}
        exec 9>"${XDG_RUNTIME_DIR:?}/qs-lock-${display##*/}.lock" || exit 1
        flock -n 9 || exit 0
        if ! "$HOME/.local/bin/qs" -p "$HOME/.config/quickshell/lock.qml"; then
            report "QuickShell locker failed. Check session security."
            exit 1
        fi
        ;;
    logout)
        mmsg dispatch quit || report "MangoWM could not end the session."
        ;;
    reboot|poweroff)
        systemctl "$1" || report "Could not run $1."
        ;;
    *) exit 2 ;;
esac

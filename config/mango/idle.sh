swayidle -w \
    timeout 150 'brightnessctl -s set 10 && brightnessctl -d 'platform::kbd_backlight' set 0' \
        resume 'brightnessctl -r && brightnessctl -rd 'platform::kbd_backlight'' \
    timeout 300 '$HOME/.config/quickshell/session-action.sh lock' \
    timeout 330 'wlopm --off \*' \
        resume 'wlopm --on \* && brightnessctl -r' \
    lock '$HOME/.config/quickshell/session-action.sh lock' \
    before-sleep 'loginctl lock-session' \
    after-resume 'wlopm --on \*'
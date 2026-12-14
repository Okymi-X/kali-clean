#!/bin/bash
# Omarchy-style system menu (Super+Escape).
set -u
choice=$(printf 'Lock\nLogout\nSuspend\nReboot\nShutdown\n' | rofi -dmenu -i -p System) || exit 0
case "$choice" in
    Lock) i3lock -c 0a0a0a ;;
    Logout) i3-msg exit ;;
    Suspend) i3lock -c 0a0a0a && systemctl suspend ;;
    Reboot) systemctl reboot ;;
    Shutdown) systemctl poweroff ;;
esac

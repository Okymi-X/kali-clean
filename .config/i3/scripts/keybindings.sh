#!/bin/bash
# List i3 keybindings in rofi (Super+K), like Omarchy's keybinding menu.
set -u
grep -E '^\s*bindsym' ~/.config/i3/config \
    | sed -E 's/^\s*bindsym (--release )?//; s/\$mod/Super/g; s/Mod1/Alt/g' \
    | awk '{k=$1; $1=""; sub(/^ /,""); printf "%-28s %s\n", k, $0}' \
    | rofi -dmenu -i -p Keys >/dev/null

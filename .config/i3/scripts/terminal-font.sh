#!/bin/bash
# Terminal font size follows a base size minus an offset, like Omarchy's
# terminal-font-follow (Pebl3 size 13: base 15, offset -2). Alacritty reloads live.
#   terminal-font.sh up|down|reset|apply
set -u
state=~/.config/kali-clean/font-base
conf=~/.config/alacritty/alacritty.toml
default=15
offset=${TERMINAL_FONT_OFFSET:--2}

base=$(cat "$state" 2>/dev/null)
[[ $base =~ ^[0-9]+$ ]] || base=$default
case "${1:-apply}" in
    up) base=$((base + 1)) ;;
    down) base=$((base > 6 ? base - 1 : base)) ;;
    reset) base=$default ;;
    apply) ;;
    *) echo "usage: $0 up|down|reset|apply" >&2; exit 2 ;;
esac
mkdir -p "$(dirname "$state")"
echo "$base" > "$state"
size=$((base + offset))

[ -f "$conf" ] || exit 0
tmp=$(mktemp)
awk -v size="$size" '
    /^\[/ { infont = ($0 == "[font]") }
    infont && /^size[[:space:]]*=/ { print "size = " size ".0"; done = 1; next }
    { print }
    END { if (!done) print "\n[font]\nsize = " size ".0" }
' "$conf" > "$tmp" && cat "$tmp" > "$conf"
rm -f "$tmp"
command -v notify-send >/dev/null && notify-send -t 1000 "Terminal font" "$size pt"
exit 0

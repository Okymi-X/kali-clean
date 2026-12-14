#!/bin/bash
# Launch Firefox whichever package provides it (firefox-esr on Kali, firefox elsewhere).
for bin in firefox-esr firefox; do
    command -v "$bin" >/dev/null 2>&1 && exec "$bin" "$@"
done
notify-send "No Firefox found" 2>/dev/null
exit 1

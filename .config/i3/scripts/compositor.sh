#!/bin/bash
# Start one compositor: picom when installed, compton otherwise. Safe to re-run
# on every i3 reload (exec_always), it replaces the running instance.
pkill -x picom 2>/dev/null
pkill -x compton 2>/dev/null
if command -v picom >/dev/null 2>&1; then
    exec picom -b --config ~/.config/picom/picom.conf
elif command -v compton >/dev/null 2>&1; then
    exec compton -b --config ~/.config/compton/compton.conf
fi

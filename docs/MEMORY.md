# Memory

## Current state
- install.sh copies every repo config into ~, plus ~/.Xresources and the touchpad udev rule under /etc/udev/rules.d.
- Test machine: Kali laptop on the LAN with ~/kali-clean checked out.

## Decisions
- 2026-12-15 T-003: tmux panes run zsh (the login shell) instead of Bash+Flyline so the prompt matches a plain terminal; Flyline stays installed for Bash.
- 2026-12-15 T-001: Xft.dpi is pinned to 96 in .Xresources so Alacritty (winit) does not scale fonts by ~1.7x on a 1920x1200 panel.
- 2026-12-15 T-001: Intel LPSS PCI controllers are kept out of runtime suspend via udev to stop touchpad "Touch jump" hesitation.

## Pitfalls
- Running install.sh over SSH needs a TTY (ssh -tt) with sudo pre-validated, since it calls sudo repeatedly.

## Commands
- bash -n install.sh   # syntax check
- ./install.sh         # idempotent install; ./install.sh --upgrade also upgrades the system

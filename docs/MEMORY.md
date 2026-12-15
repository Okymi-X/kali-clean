# Memory

## Current state
- install.sh copies every repo config into ~, plus ~/.Xresources and the touchpad udev rule under /etc/udev/rules.d.
- Test machine: Kali laptop on the LAN with ~/kali-clean checked out.

## Decisions
- 2026-12-15 T-004: aliases and functions live in .config/shell/common.sh, sourced by .zshrc and flyline/init.bash; keep it Bash+zsh portable (no ${x,,}, read -a, zsh glob qualifiers outside eval).
- 2026-12-15 T-003: tmux panes run zsh (the login shell) instead of Bash+Flyline so the prompt matches a plain terminal; Flyline stays installed for Bash.
- 2026-12-15 T-001: Xft.dpi is pinned to 96 in .Xresources so Alacritty (winit) does not scale fonts by ~1.7x on a 1920x1200 panel.
- 2026-12-15 T-001: Intel LPSS PCI controllers are kept out of runtime suspend via udev to stop touchpad "Touch jump" hesitation.

## Pitfalls
- Flameshot 14 captures via xdg-desktop-portal, which has no Screenshot backend under i3; install.sh sets useX11LegacyScreenshot=true or the capture hangs silently.
- Kali's docker.io ships only the daemon; the docker command is in docker-cli.
- tooling.sh clean must not remove python3-impacket, sqlmap and similar: legion, enum4linux, set etc. depend on them, so clean keeps those per package.
- Over ssh the login shell is zsh: a bare ====== word triggers equals expansion and aborts the command line.
- Aliases defined before functions in common.sh expand inside Bash function bodies (rm -> rm -i); use `command rm` in functions.
- Debian installs bat as batcat; common.sh aliases bat accordingly.
- Running install.sh over SSH needs a TTY (ssh -tt) with sudo pre-validated, since it calls sudo repeatedly.

## Commands
- bash -n install.sh   # syntax check
- ./install.sh         # idempotent install; ./install.sh --upgrade also upgrades the system

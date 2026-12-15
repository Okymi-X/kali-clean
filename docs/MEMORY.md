# Memory

## Current state
- install.sh copies every repo config into ~, plus ~/.Xresources and the touchpad udev rule under /etc/udev/rules.d.
- Test machine: Kali laptop on the LAN with ~/kali-clean checked out.

## Decisions
- 2026-12-15 T-004: aliases and functions live in .config/shell/common.sh, sourced by .zshrc and flyline/init.bash; keep it Bash+zsh portable (no ${x,,}, read -a, zsh glob qualifiers outside eval).
- 2026-12-15 T-013: Alacritty and tmux run Bash with Flyline, but Flyline renders the SIMPLE robbyrussell prompt (arrow + cyan basename + git:(branch) via .config/flyline/git-prompt.sh), not its fancy box. Prompt look is unchanged from the zsh one. zsh stays the login shell. Supersedes T-008.
- 2026-12-15 T-001: Xft.dpi is pinned to 96 in .Xresources so Alacritty (winit) does not scale fonts by ~1.7x on a 1920x1200 panel.
- 2026-12-15 T-001: Intel LPSS PCI controllers are kept out of runtime suspend via udev to stop touchpad "Touch jump" hesitation.

## Pitfalls
- impacket ships ping.py, split.py, net.py, smbclient.py, mimikatz.py: never link bare names that exist in /usr/bin; tooling aliases phase skips and removes them.
- Kept Kali duplicates (python3-impacket, impacket-scripts, sqlmap, mitmproxy, sslyze, wafw00f, smtp-user-enum, python3-shodan, python3-ldapdomaindump, python3-argcomplete, python3-httpx) are dependencies of legion, enum4linux, theharvester, wapiti etc.; ~/.local/bin and ~/go/bin win PATH.
- A tmux server keeps the config it started with; kill it (or source-file) after changing default-shell.
- Flameshot 14 captures via xdg-desktop-portal, which has no Screenshot backend under i3; install.sh sets useX11LegacyScreenshot=true or the capture hangs silently.
- Kali's docker.io ships only the daemon; the docker command is in docker-cli.
- tooling.sh clean must not remove python3-impacket, sqlmap and similar: legion, enum4linux, set etc. depend on them, so clean keeps those per package.
- Over ssh the login shell is zsh: a bare ====== word triggers equals expansion and aborts the command line.
- Aliases defined before functions in common.sh expand inside Bash function bodies (rm -> rm -i); use `command rm` in functions.
- Debian installs bat as batcat; common.sh aliases bat accordingly.
- Running install.sh over SSH needs a TTY (ssh -tt) with sudo pre-validated, since it calls sudo repeatedly.

## Payloads
- 2026-12-15 T-007/T-008: payloads live in /opt/payloads/{linux,windows,scripts} (owned by the user, migrated from ~/payloads); served by the servepl alias; attacker-side chisel and ligolo-proxy symlinked into ~/.local/bin (agents stay payload-only). Release tags pinned in PAYLOAD_DL/PAYLOAD_ZIP/PAYLOAD_GIT; PEASS uses /releases/latest/download. ~/payloads is gitignored (not committed, ~482M).

## sudo
- 2026-12-15 T-011: /etc/sudoers.d/kali-clean-path sets Defaults secure_path with the per-user bin dirs so `sudo nxc`/`sudo certipy`/`sudo mitm6` resolve. Tradeoff: user-writable dirs in root's secure_path, acceptable on a single-user pentest box. Regenerated from $HOME by tooling.sh env phase.

## Flyline
- 2026-12-15 T-014: flycomp synthesis must be turned on explicitly (flyline suggestions flycomp --enabled true); --use-flycomp alone only consumes results. With it, Tab completes subcommands/options/args (git, ls, apt, systemctl) via man/--help under bwrap, cached in ~/.cache/flyline/flycomp. Needs bwrap + man-db. Some commands with odd help formats (e.g. `ip -`) still fall back to files.

## Flyline cursor/completion
- 2026-12-15 T-016: completion for the whole per-user toolkit, not just nxc. argcomplete (explicit list nxc/netexec/certipy/certipy-ad/checkov, cached in ~/.cache/flyline/argcomplete.bash) gives full completion; all other ~/.local/bin, ~/go/bin, ~/.cargo/bin tools get complete -F _longopt (parses --help for --options). Do NOT auto-register argcomplete from "venv ships argcomplete": impacket pulls it transitively but its scripts do not use it, and registering it would EXECUTE the tool on Tab. pipx wrappers carry no PYTHON_ARGCOMPLETE_OK marker, so support cannot be detected. T-017 removed that limit: _kc_opts (uses _init_completion for reliable cur under Flyline) extracts single- AND double-dash flags from --help via grep -oE then sed to strip only each line leading space (NOT tr -d which eats the newlines and mashes all flags into one word). Applied to per-user dirs plus an explicit /usr/bin Go-CLI list (nuclei, httpx, ...).
- 2026-12-15 T-015: the "blue line" was Flyline's animated cursor (set-cursor --backend flyline --style accent --interpolate 18) streaking across redraws; fixed by set-cursor --backend terminal. nxc/netexec can't be synthesised by flycomp (Python --help), so register argcomplete for them UNCONDITIONALLY (not gated on command -v, since tooling-env adds ~/.local/bin to PATH after flyline init runs). Do not flycomp-blacklist them, or flyline skips the complete spec and falls back to files.

## Commands
- bash -n install.sh   # syntax check
- ./install.sh         # idempotent install; ./install.sh --upgrade also upgrades the system

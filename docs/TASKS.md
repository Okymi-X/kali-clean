# Tasks

Format: team-git-workflow references/docs-contract.md. One task = one branch = one merge.

## T-001 Install Xresources and touchpad udev rule from install.sh
- Status: done
- Type: feat
- Branch: feat/T-001-install-xresources-udev
- Depends: -
- Acceptance: install.sh places ~/.Xresources, merges it with xrdb when X is running, and installs /etc/udev/rules.d/90-kali-clean-touchpad.rules
- Verification: bash -n install.sh -> no errors; ./install.sh on the LAN test laptop -> "Done.", ~/.Xresources placed, udev rule present and identical (skipped), intel-lpss power/control = on (2026-12-15)

## T-002 Switch wallpaper back to the dark Pebble contour
- Status: done
- Type: chore
- Branch: feat/T-002-pebble-wallpaper
- Depends: -
- Acceptance: .fehbg and README point at .wallpaper/pebble-04-contour-3840x2160.png; jinx-3840.jpg removed
- Verification: grep -rn jinx -> no matches; pebble mean luminance 7/255 via PIL (2026-12-15)

## T-003 Run zsh in tmux panes so the prompt matches a plain terminal
- Status: done
- Type: feat
- Branch: feat/T-003-tmux-zsh
- Depends: -
- Acceptance: new tmux windows start zsh (robbyrussell prompt) when zsh is installed, Bash otherwise
- Verification: tmux -f .tmux.conf on the LAN test laptop -> default-shell /usr/bin/zsh, new-window pane_current_command zsh; local host without zsh -> /bin/bash (2026-12-15)

## T-004 Share shell helpers between zsh and Bash, install their tools, flameshot on mod+Ctrl+s
- Status: done
- Type: feat
- Branch: feat/T-004-shared-shell-helpers
- Depends: T-003
- Acceptance: server, myip, mytun0, tgt, vpn and every alias work in plain-terminal zsh, tmux zsh and Bash; install.sh installs the tools they call; mod+Ctrl+s opens flameshot gui
- Verification: bash -n and zsh -n on common.sh -> ok; on the LAN test laptop zsh -ic and bash -ic list ll/bat/serve/tunip aliases and z/server/myip/mytun0/tgt/vpn functions; myip -> 192.168.1.5; __kc_valid_ipv4 accepts 10.10.11.5, rejects 300.1.1.1; install.sh -> "Installing: eza bat zoxide subfinder penelope docker.io", Done; i3-msg reload -> success with bindsym $mod+Ctrl+s (2026-12-15)

## T-005 Tooling covers every helper dependency; flameshot and docker work under i3
- Status: done
- Type: fix
- Branch: feat/T-005-tooling-helper-deps
- Depends: T-004
- Acceptance: tooling.sh installs uploadserver, ffuf, subfinder, seclists, openvpn, fping and finishes without failures; clean keeps Kali packages other tools depend on; flameshot gui opens under i3; docker and docker compose run
- Verification: on the LAN test laptop ./tooling.sh --yes -> "Done." with no failures; zsh -ic command -v for netexec nxc uploadserver subfinder ffuf httpx penelope fping openvpn eza zoxide docker sqlmap impacket-secretsdump bloodhound-ce-python -> none missing, seclists present; flameshot full -p -> capture saved, gui overlay visible; docker --version 28.5.2, docker compose 2.40.3 (2026-12-15)

## T-006 No duplicate tools, no shadowed system commands; Flyline in terminal and tmux
- Status: done
- Type: fix
- Branch: fix/T-006-tooling-dedupe
- Depends: T-005
- Acceptance: per-user tools win PATH with no shadowing of system commands (ping, split, net, smbclient); removable Kali duplicates are removed; no broken links in ~/.local/bin; Alacritty and tmux panes both start Bash with Flyline
- Verification: on the LAN test laptop ./tooling.sh --yes --only clean -> removed 14 packages (ffuf subfinder penelope python3-lsassy python3-pypykatz python3-msldap python3-masky python3-dploot python3-pywerview dotnet-6.0 stack); --only aliases -> removed shadowing links mimikatz net ping6 ping smbclient split; ping/split/net/smbclient resolve to /usr/bin; find ~/.local/bin -xtype l -> none; secretsdump, bloodhound-ce-python, certipy, sqlmap, ffuf, subfinder, httpx, lsassy, dotnet start; nxc --version prints 1.5.1; Alacritty screenshot shows Flyline prompt with shell=/bin/bash; tmux new-window pane_current_command bash (2026-12-15)

## T-007 Stage offensive payload collection under ~/payloads
- Status: done
- Type: feat
- Branch: feat/T-007-payloads
- Depends: T-005
- Acceptance: tooling.sh payloads phase populates ~/payloads/{linux,windows,scripts} with PEASS, pspy, chisel, ligolo, the potato collection (GodPotato, PrintSpoofer, RoguePotato, JuicyPotatoNG, SigmaPotato, RunasCs), SharpCollection and the PowerShell script repos (nishang, PowerSploit, PrivescCheck, Powermad); servepl serves ~/payloads; terminal prompt unchanged
- Verification: on the LAN test laptop ./tooling.sh --only payloads -> 5 repos + 20 files + 3 archives all ok; file(1) confirms linux ELF (pspy64, chisel, ligolo-agent/proxy) and Windows PE (potatoes, winPEAS, chisel.exe); chisel --version 1.12.0, pspy v1.2.1, ligolo 0.9.3 run; ps1 counts nishang 87 / PowerSploit 34 / PrivescCheck 35; SharpCollection 786 exe; ~/payloads 482M (2026-12-15)

## T-008 Move payloads to /opt, restore the simple zsh prompt
- Status: done
- Type: fix
- Branch: feat/T-008-opt-payloads-simple-prompt
- Depends: T-007
- Acceptance: payloads live in /opt/payloads owned by the user (migrated from ~/payloads); servepl serves /opt/payloads; Alacritty and tmux open the login shell (zsh) with the simple robbyrussell prompt; nishang and the .ps1 repos present under /opt/payloads/scripts
- Verification: on the LAN test laptop ./tooling.sh --only payloads -> "Migrating ~/payloads -> /opt/payloads", moved; stat /opt/payloads -> okymi:okymi 775, ~/payloads removed; find scripts -iname '*.ps1' -> 158 (nishang 87); Alacritty+tmux screenshot shows robbyrussell prompt, shell=/usr/bin/zsh, tmux_shell=-zsh; servepl -> serving /opt/payloads (2026-12-15)

## T-009 Repo cleanup: trim trailing blank line, prune merged branches
- Status: done
- Type: chore
- Branch: chore/T-009-cleanup
- Depends: T-008
- Acceptance: no tracked backup/temp files; config files end with a single newline; merged task branches deleted; teamflow check passes; main pushed
- Verification: git ls-files | grep bak/swp/orig -> none; alacritty.toml ends with one newline; 9 merged branches deleted; teamflow check -> 0 errors (2026-12-15)

## T-010 Expose chisel and ligolo-proxy on PATH
- Status: done
- Type: feat
- Branch: feat/T-010-pivot-path
- Depends: T-008
- Acceptance: the attacker-side pivot tools chisel and ligolo-proxy are symlinked into ~/.local/bin from /opt/payloads/linux; agents stay payload-only
- Verification: on the LAN test laptop ./tooling.sh --only payloads -> "chisel -> /opt/payloads/linux/chisel", "ligolo-proxy -> ..."; zsh command -v resolves both to ~/.local/bin; chisel --version 1.12.0, ligolo-proxy 0.9.3 run (2026-12-15)

## T-011 Per-user tools resolve under sudo
- Status: done
- Type: feat
- Branch: feat/T-011-sudo-securepath
- Depends: T-005
- Acceptance: tooling.sh installs /etc/sudoers.d/kali-clean-path (validated by visudo) extending secure_path with ~/.local/bin, ~/go/bin, ~/.cargo/bin, ~/.dotnet, ~/.pdtm/go/bin, ~/.npm-global/bin so sudo <tool> resolves per-user installs
- Verification: on the LAN test laptop ./tooling.sh --only env -> "sudo resolves ..."; sudo sh -c 'command -v' finds nxc, certipy, chisel, ligolo-proxy, mitm6, bloodyAD in ~/.local/bin and impacket/sqlmap too; drop-in is root:root 0440, visudo -cq passes (2026-12-15)

## T-012 Update README and docs for this session's changes
- Status: done
- Type: docs
- Branch: docs/T-012-readme
- Depends: T-011
- Acceptance: README documents the simple zsh prompt, .Xresources, touchpad udev, flameshot fix, docker, /opt/payloads, chisel/ligolo-proxy on PATH and the sudo secure_path drop-in; the garbled flyline row and stale pipx count/phase list are fixed; tooling.sh --help lists the payloads phase
- Verification: bash -n tooling.sh ok; README table and tooling section render without the duplicated flyline text; pipx count 100, phase list includes payloads; MEMORY payload line de-duplicated (2026-12-15)

## T-013 Run Flyline with the simple robbyrussell prompt
- Status: done
- Type: feat
- Branch: feat/T-013-flyline-simple-prompt
- Depends: T-008
- Acceptance: Alacritty and tmux run Bash so Flyline loads; Flyline renders the simple robbyrussell prompt (coloured arrow, cyan basename, git:(branch) with dirty mark) instead of its fancy box; zsh stays the login shell; the prompt looks the same as before
- Verification: on the LAN test laptop install.sh deploys git-prompt.sh (755); screenshot shows the arrow + cwd prompt with Flyline syntax highlighting active; git-prompt.sh prints the git branch segment in a repo and nothing in /tmp; tmux + alacritty both run bash; FLYLINE_LAST_COMMAND_DURATION reference removed (2026-12-15)

## T-014 Flyline completes commands/options/arguments, not just files
- Status: done
- Type: fix
- Branch: feat/T-014-flycomp
- Depends: T-013
- Acceptance: flyline suggestions flycomp --enabled true in init.bash so Tab synthesizes completions (subcommands, options, arguments) from man pages / --help under the bwrap sandbox, cached under ~/.cache/flyline/flycomp
- Verification: on the LAN test laptop, fresh bash+flyline from the config: git chec->git checkout; ls -- lists 69 options; apt inst->apt install with package args (73371); systemctl --no lists --no-block/--no-pager/etc. bwrap and man present (2026-12-15)

## T-015 Fix the blue cursor streak and make nxc/netexec complete
- Status: done
- Type: fix
- Branch: fix/T-015-cursor-nxc
- Depends: T-014
- Acceptance: Flyline uses the terminal's native cursor (no blue animated trail); nxc and netexec Tab-complete real flags via argcomplete, registered unconditionally so PATH ordering in .bashrc does not matter
- Verification: on the LAN test laptop, fresh Alacritty shows a plain block cursor with no blue streak; from init.bash complete -p nxc is set and nxc --<Tab> lists --debug/--dns-server/--dns-timeout/--help (14) in ~0.25s; the old blue-line terminals are pre-fix sessions (2026-12-15)

## T-016 Complete all per-user security tools, not just nxc
- Status: done
- Type: feat
- Branch: feat/T-016-complete-all-tools
- Depends: T-015
- Acceptance: argcomplete-driven tools (nxc, netexec, certipy, checkov) Tab-complete subcommands and flags; every other pipx/Go/Cargo tool in ~/.local/bin, ~/go/bin and ~/.cargo/bin gets long-option completion from bash-completion _longopt (reads the tool --help on demand) instead of filenames; bash-completion is sourced if the login shell has not; argcomplete specs cached under ~/.cache/flyline to keep shell startup near 0.6s
- Verification: on the LAN laptop, nxc/certipy show subcommands via argcomplete; bloodyAD (15), ntlmrelayx.py (65), coercer, ffuf complete long options via _longopt; 2nd-shell startup 0.63s. Known limit: Go tools with single-dash flags (nuclei) and impacket scripts using -flag cannot be synthesised and still fall back to files (2026-12-15)

## T-017 Complete single-dash flags too (impacket, Go tools)
- Status: done
- Type: fix
- Branch: fix/T-017-dash-opts
- Depends: T-016
- Acceptance: a _kc_opts completion (built on bash-completion _init_completion) reads a tool's --help and offers BOTH single-dash (-just-dc, -dc-ip, Go -silent) and double-dash (--domain) options, so impacket scripts and Go CLIs complete their real flags instead of filenames; applied to ~/.local/bin, ~/go/bin, ~/.cargo/bin and to common Go CLIs Kali ships in /usr/bin (nuclei, httpx, naabu, ...) that lack a spec; argcomplete and system specs are left untouched
- Verification: on the LAN laptop, secretsdump.py - (37), GetUserSPNs.py - (21), nuclei - (354), bloodyAD -- (15) all list real flags; nxc/certipy still argcomplete; git still system completion; 2nd-shell startup ~0.65s (2026-12-15)

## T-019 Restore terminal file-type icons (Nerd Font)
- Status: done
- Type: fix
- Branch: fix/T-019-nerd-font-icons
- Depends: T-001
- Acceptance: eza --icons glyphs in ls/ll render as real file-type icons instead of tofu boxes; Alacritty uses GeistMono Nerd Font Mono (same Geist Mono letterforms plus Nerd Font icons); install.sh installs the Nerd Font from ryanoasis/nerd-fonts alongside Geist Mono
- Verification: on the LAN laptop, cd /opt then ls and ll show folder icons before microsoft/payloads (no boxes); prompt arrow and git segment unchanged (2026-12-15)

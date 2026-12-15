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

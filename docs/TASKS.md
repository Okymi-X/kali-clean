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

# Tasks

Format: team-git-workflow references/docs-contract.md. One task = one branch = one merge.

## T-001 Install Xresources and touchpad udev rule from install.sh
- Status: done
- Type: feat
- Branch: feat/T-001-install-xresources-udev
- Depends: -
- Acceptance: install.sh places ~/.Xresources, merges it with xrdb when X is running, and installs /etc/udev/rules.d/90-kali-clean-touchpad.rules
- Verification: bash -n install.sh -> no errors; ./install.sh on the LAN test laptop -> "Done.", ~/.Xresources placed, udev rule present and identical (skipped), intel-lpss power/control = on (2026-12-15)

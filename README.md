# kali-clean

i3 desktop for Kali. Flat near-black palette, Geist Mono everywhere, 1px square
borders, no shadows or transparency. Firefox chrome is styled to match.

![contour](.wallpaper/pebble-04-contour-3840x2160.png)

## Install

Clone and run as your normal user (not root):

```
git clone https://github.com/USER/kali-clean
cd kali-clean
./install.sh
```

It updates the system, installs i3 (gaps are built in since 4.22) and the other
packages it needs, installs Geist Mono, and copies every config in
this repo into `~`. Expect it to take a while.

Reboot afterwards and pick i3 from the session menu on the login screen.

An existing `~/.zshrc` and `~/.tmux.conf` are backed up to `.bak` copies before they get replaced.

## What it sets up

| Path | What |
| --- | --- |
| `.config/i3/config` | window manager, keybindings, bar |
| `.config/i3/i3blocks.conf` | status bar: cpu, memory, disk, network, clock |
| `.config/i3/blocks/` | the blocklet scripts (i3blocks ships only the daemon) |
| `.config/i3/scripts/open-terminal-cwd.sh` | new terminal opens in the focused window's cwd |
| `.config/i3/clipboard_fix.sh` | keeps clipboard contents after the owner exits |
| `.config/alacritty/alacritty.toml` | terminal colors and font |
| `.config/rofi/` | launcher + `contour` theme |
| `.config/compton/compton.conf` | compositor (default) |
| `.config/picom/picom.conf` | picom equivalent, see below |
| `.config/gtk-3.0/settings.ini` | Arc-Dark + Papirus-Dark |
| `.config/firefox/` | `userChrome.css`, `userContent.css`, prefs |
| `.tmux.conf` | Omarchy tmux keybindings + Ctrl+Space prefix layer, TPM plugins |
| `.zshrc` | oh-my-zsh, autosuggestions, syntax highlighting, cwd tracking |
| `.fehbg` / `.wallpaper/` | wallpaper |

## Keys

Mod is Super.

| Key | Action |
| --- | --- |
| `mod+Return` | terminal in the current directory |
| `mod+d` | rofi |
| `mod+Shift+f` | firefox |
| `mod+P` | flameshot |
| `mod+Shift+q` | close window |
| `mod+Shift+w` | close every window on this workspace |
| `mod+j/k/l/;` | focus left/down/up/right (arrows work too) |
| `mod+Shift+` same | move window |
| `mod+h` / `mod+v` | split horizontal / vertical |
| `mod+f` | fullscreen |
| `mod+s` / `mod+w` / `mod+e` | stacking / tabbed / split |
| `mod+Shift+space` | float |
| `mod+1..9` | workspace |
| `mod+Shift+1..9` | move window to workspace |
| `mod+r` | resize mode |
| `mod+Shift+c` | reload config |
| `mod+Shift+e` | exit i3 |

## Compositor

compton runs by default because it works on more hardware. `picom.conf` is a
ready-made equivalent — install picom, then swap the `exec_always` line in
`~/.config/i3/config` for the commented picom one above it.

## Firefox

The installer drops `userChrome.css` / `userContent.css` into every profile it
finds in `~/.mozilla/firefox/profiles.ini` and merges the prefs from
`.config/firefox/user.js` (including the one that makes Firefox load those
files at all). Restart Firefox afterwards.

On a fresh install Firefox has no profile until it has been opened once, so
open and close it, then re-run `./install.sh` to apply the styling.

## Credits

Forked from [xct/kali-clean](https://github.com/xct/kali-clean).

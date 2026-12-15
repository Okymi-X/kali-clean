# kali-clean

i3 desktop for Kali. Flat near-black palette, Geist Mono everywhere, 1px square
borders, no shadows or transparency. Firefox chrome is styled to match.

![pebble](.wallpaper/pebble-04-contour-3840x2160.png)

## Install

Clone and run as your normal user (not root):

```
git clone https://github.com/Okymi-X/kali-clean
cd kali-clean
./install.sh
```

It installs only the packages that are missing (picking `picom` or `compton`,
`firefox-esr` or `firefox`, whichever the repos have), repairs an interrupted
dpkg first, installs Geist Mono and its Nerd Font (for terminal file-type icons), Flyline and the tmux plugins, and copies every config in
this repo into `~`. It also pins the screen DPI (`.Xresources`), installs a udev
rule that stops the touchpad stuttering, points Flameshot at the X11 grabber so
screenshots work under i3, and sets up Docker (service enabled, your user added
to the `docker` group). `./install.sh --upgrade` also runs a full system upgrade
first.

It is safe to re-run, including on a machine where i3 is already set up: any
config it would replace is kept as `<file>.bak-<timestamp>` when its contents
differ, i3 validates the new config, and a running i3 is reloaded. Problems
that do not stop the install are listed at the end.

Reboot afterwards and pick i3 from the session menu on the login screen.

## What it sets up

| Path | What |
| --- | --- |
| `.config/i3/config` | window manager, keybindings, bar |
| `.config/i3/i3blocks.conf` | status bar: cpu, memory, disk, network, clock |
| `.config/i3/blocks/` | the blocklet scripts (i3blocks ships only the daemon) |
| `.config/i3/scripts/` | terminal-in-cwd, system menu, keybindings list |
| `.config/i3/clipboard_fix.sh` | keeps clipboard contents after the owner exits |
| `.config/alacritty/alacritty.toml` | terminal colors and font |
| `.config/rofi/` | launcher + `contour` theme |
| `.config/compton/compton.conf` | compositor (default) |
| `.config/picom/picom.conf` | picom equivalent, see below |
| `.config/gtk-3.0/settings.ini` | Arc-Dark + Papirus-Dark |
| `.config/firefox/` | `userChrome.css`, `userContent.css`, prefs |
| `.tmux.conf` | Omarchy tmux keybindings + Ctrl+Space prefix layer, TPM plugins |
| `.config/flyline/` | Flyline Bash line editor; `git-prompt.sh` renders the simple prompt; aliases via `common.sh` |
| `.config/shell/common.sh` | aliases and functions shared by zsh and Bash (`server`, `myip`, `mytun0`, `tgt`, `vpn`, ...) |
| `.zshrc` | oh-my-zsh, the simple robbyrussell prompt, autosuggestions, syntax highlighting, cwd tracking |
| `.Xresources` | screen DPI pin (keeps Alacritty fonts from scaling up) |
| `system/udev/` | touchpad LPSS rule (installed to `/etc/udev/rules.d`) |
| `.fehbg` / `.wallpaper/` | wallpaper |

A plain Alacritty window and tmux panes run Bash with Flyline (its line editor,
history and autosuggestions), configured to show the same simple robbyrussell
prompt — coloured arrow, current directory, `git:(branch)`. zsh stays the login
shell (SSH, scripts), also with the robbyrussell prompt, so the prompt looks the
same everywhere. The helpers in `.config/shell/common.sh` load in both shells.
Flyline uses the terminal's own cursor, so there is no animated accent bar.

Tab completion resolves the per-user security tools that pipx, Go and Cargo
install, which otherwise fall back to filenames:

- `nxc`, `netexec`, `certipy` and `checkov` complete subcommands, flags and
  values through their own argcomplete engine (specs cached under
  `~/.cache/flyline/` so shell startup stays near 0.6s).
- Every other tool in `~/.local/bin`, `~/go/bin`, `~/.cargo/bin` — and the Go
  CLIs Kali ships in `/usr/bin` (nuclei, httpx, naabu, katana, ...) — completes
  its real options through `_kc_opts`, which reads the tool's `--help` on demand
  and offers both single-dash (`-dc-ip`, `-silent`) and double-dash (`--domain`)
  flags. System commands (git, apt) keep their bash-completion specs.

## Keys

Mod is Super. Bindings follow Omarchy; `mod+k` lists them all in rofi.

| Key | Action |
| --- | --- |
| `mod+Return` | terminal in the current directory |
| `mod+Alt+Return` | terminal attached to tmux session `Work` |
| `mod+Shift+Return` / `mod+Shift+b` | firefox (`+Alt` private) |
| `mod+Shift+f` | file manager |
| `mod+Space` / `mod+Alt+Space` | app launcher |
| `mod+Escape` | system menu (lock, logout, suspend, reboot, shutdown) |
| `mod+k` | keybindings |
| `Print` / `mod+Ctrl+s` / `mod+Ctrl+Alt+c` | screenshot (flameshot) |
| `mod+c` / `mod+v` / `mod+x` | universal copy / paste / cut |
| `mod+w` / `mod+q` | close window |
| `Ctrl+Alt+Delete` | close all windows |
| `mod+f` | fullscreen |
| `mod+t` | toggle floating |
| `mod+j` | toggle split direction |
| `mod+o` | pop window out (float + sticky) |
| `mod+Arrows` | focus |
| `mod+Shift+Arrows` | swap window |
| `Alt+Tab` / `Shift+Alt+Tab` | next / previous window |
| `Ctrl+Alt+Tab` | next monitor |
| `mod+minus` / `mod+equal` | grow / shrink width (`+Shift` height, `+Alt` a little, `+Ctrl` a lot) |
| `mod+s` / `mod+Alt+s` | show scratchpad / send window to it |
| `mod+1..0` | workspace |
| `mod+Shift+1..0` | move window to workspace and follow |
| `mod+Shift+Alt+1..0` | move window to workspace silently |
| `mod+Tab` / `mod+Shift+Tab` / `mod+Ctrl+Tab` | next / previous / last workspace |
| `mod+Ctrl+l` | lock |
| `mod+Shift+l` | blank screens |
| `mod+Shift+n` / `mod+Shift+t` / `mod+Shift+q` | editor (nvim) / btop / calculator |
| `mod+Alt+k` | tmux keybindings |
| `mod+Shift+Space` / `mod+Shift+Backspace` | toggle bar / toggle gaps |
| `mod+Ctrl+Alt+equal` / `minus` / `0` | terminal font bigger / smaller / reset (base 15, terminal = base - 2 = 13, Pebl3 default) |
| media, volume, brightness keys | pactl / playerctl / brightnessctl (`Alt` = fine steps) |
| `mod+r` | resize mode |
| `mod+Shift+c` / `mod+Shift+r` | reload / restart i3 |

## Security tooling

`./tooling.sh` is separate from the desktop installer. It puts per-user tool
dirs first on `PATH` (`~/.config/kali-clean/tooling-env.sh`), removes Kali's
packaged copies of tools it replaces (after showing them and asking; it refuses
if apt would take anything else along), then installs:

- 100 pipx apps (impacket, netexec, certipy, bloodyAD, sqlmap, ...), each on the
  Python version it needs (uv provides 3.11 / 3.12 / 3.13)
- uv tools (plaso, dissect, unfurl, ...), Go recon tools, cargo crates, npm tools
- extras: libyal DFIR utils, regripper, sliver, havoc, burpsuite, kerbrute,
  hayabusa, velociraptor, avml, ngrok, Eric Zimmerman tools on .NET,
  Didier Stevens suite, ALEAPP / iLEAPP, `fastscan`
- dev: MinGW, musl, aarch64 cross-gcc, clang/lld/llvm, nasm, cmake, ninja,
  gdb, radare2, ghidra, upx, osslsigncode, wine; Rust targets for Windows
  (gnu + msvc via cargo-xwin), musl and aarch64 with linkers configured
- impacket scripts as `getST`, `getST.py` and `impacket-getST` (bare names are
  skipped when they would shadow a system command such as `ping` or `net`)
- payloads staged under `/opt/payloads/{linux,windows,scripts}` for transfer to
  targets (PEASS, pspy, chisel, ligolo, the potato collection, SharpCollection,
  and the PowerShell repos nishang / PowerSploit / PrivescCheck); `chisel` and
  `ligolo-proxy` are also put on `PATH` for attacker-side use, and the `servepl`
  alias serves the directory over HTTP
- a sudoers drop-in (`/etc/sudoers.d/kali-clean-path`) so per-user tools such as
  `sudo nxc` / `sudo certipy` / `sudo mitm6` resolve under `sudo`

```
./tooling.sh --dry-run      # see what it would do
./tooling.sh                # everything
./tooling.sh --only dev     # one phase: env clean pipx uv go cargo npm extras payloads dev aliases
./tooling.sh --upgrade      # also update what is already installed
```

Re-running only installs what is missing. Failures are listed at the end.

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

Forked from [Pebl3/kali-clean](https://github.com/Pebl3/kali-clean) (Alacritty theme, Geist Mono font setup and size, i3 and rofi look), itself based on [xct/kali-clean](https://github.com/xct/kali-clean). The tmux colours reuse the Pebl3 palette.

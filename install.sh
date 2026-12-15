#!/bin/bash
# Kali i3 dotfiles installer. Safe to re-run: installed packages are skipped,
# existing configs are backed up before being replaced, and downloads are
# skipped when the same version is already in place.
#
#   ./install.sh            install / update
#   ./install.sh --upgrade  also run a full system upgrade first
set -euo pipefail

UPGRADE=0
for arg in "$@"; do
    case "$arg" in
        --upgrade) UPGRADE=1 ;;
        -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done

if [ "$EUID" -eq 0 ]; then
    echo "Run as your normal user, not root." >&2
    exit 1
fi

REPO="$(cd "$(dirname "$0")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
WARNINGS=()

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarn:\033[0m %s\n' "$*" >&2; WARNINGS+=("$*"); }
trap 'echo "install.sh failed at line $LINENO: $BASH_COMMAND" >&2' ERR

APT=(sudo env DEBIAN_FRONTEND=noninteractive apt-get -y -o DPkg::Lock::Timeout=300)

# Copy one file into place. An existing file with different contents is kept
# as <file>.bak-<timestamp>; identical files are left untouched.
place() {
    local src=$1 dst=$2 mode=${3:-644}
    mkdir -p "$(dirname "$dst")"
    if [ -e "$dst" ] && ! cmp -s "$src" "$dst"; then
        cp -a "$dst" "$dst.bak-$STAMP"
        echo "    backed up $dst -> $dst.bak-$STAMP"
    fi
    install -m "$mode" "$src" "$dst"
}

pkg_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q '^install ok installed$'; }
pkg_available() { [ -n "$(apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ {print $2}' | grep -v '(none)')" ]; }

# ---------------------------------------------------------------- packages
log "Repairing any interrupted package operations"
sudo dpkg --configure -a
"${APT[@]}" --fix-broken install

log "Updating package lists"
"${APT[@]}" update
if [ "$UPGRADE" -eq 1 ]; then
    log "Upgrading the system"
    "${APT[@]}" full-upgrade
fi

# "a|b" means: use a, or b when a is not available.
PACKAGES=(
    wget curl git jq unzip fontconfig x11-utils x11-xserver-utils libnotify-bin
    i3 i3blocks i3status i3lock xdotool rofi feh unclutter "picom|compton"
    arandr flameshot thunar lxappearance arc-theme papirus-icon-theme imagemagick
    alacritty "firefox-esr|firefox"
    zsh zsh-autosuggestions zsh-syntax-highlighting
    tmux xclip btop neovim gnome-calculator pulseaudio-utils playerctl brightnessctl
    eza bat zoxide fping xxd unrar 7zip pipx docker.io docker-cli docker-compose docker-buildx
)

to_install=()
for entry in "${PACKAGES[@]}"; do
    chosen=""
    IFS='|' read -ra options <<< "$entry"
    for p in "${options[@]}"; do
        if pkg_installed "$p"; then chosen="-"; break; fi
    done
    [ "$chosen" = "-" ] && continue
    for p in "${options[@]}"; do
        if pkg_available "$p"; then chosen=$p; break; fi
    done
    if [ -n "$chosen" ]; then
        to_install+=("$chosen")
    else
        warn "package not available: ${entry//|/ or }"
    fi
done

if [ "${#to_install[@]}" -gt 0 ]; then
    log "Installing: ${to_install[*]}"
    if ! "${APT[@]}" install --no-install-recommends "${to_install[@]}"; then
        warn "batch install failed, retrying packages one by one"
        "${APT[@]}" --fix-broken install || true
        for p in "${to_install[@]}"; do
            "${APT[@]}" install --no-install-recommends "$p" || warn "could not install $p"
        done
    fi
else
    log "All packages already installed"
fi

# ---------------------------------------------------------------- font
if [ -n "$(fc-list ':family=Geist Mono' 2>/dev/null)" ]; then
    log "Geist Mono already installed"
else
    log "Installing Geist Mono"
    tmp="$(mktemp -d)"
    curl -fL -o "$tmp/geist.zip" https://github.com/vercel/geist-font/releases/download/v1.9.2/geist-font-v1.9.2.zip
    unzip -qo "$tmp/geist.zip" -d "$tmp"
    mkdir -p ~/.local/share/fonts/GeistMono
    cp "$tmp"/geist-font/GeistMono/ttf/*.ttf ~/.local/share/fonts/GeistMono/
    rm -rf "$tmp"
    fc-cache -f
fi

# GeistMono Nerd Font: same letterforms with icon glyphs, so Alacritty renders
# the eza/ls file-type icons instead of tofu boxes.
if [ -n "$(fc-list ':family=GeistMono Nerd Font Mono' 2>/dev/null)" ]; then
    log "GeistMono Nerd Font already installed"
else
    log "Installing GeistMono Nerd Font"
    tmp="$(mktemp -d)"
    curl -fL -o "$tmp/GeistMono.zip" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/GeistMono.zip
    mkdir -p ~/.local/share/fonts/GeistMonoNerdFont
    unzip -qo "$tmp/GeistMono.zip" -d ~/.local/share/fonts/GeistMonoNerdFont -x "*.md" "LICENSE"
    rm -rf "$tmp"
    fc-cache -f
fi

# ---------------------------------------------------------------- configs
log "Installing configs"
mkdir -p ~/.cache/i3
place "$REPO"/.config/i3/config ~/.config/i3/config
place "$REPO"/.config/i3/i3blocks.conf ~/.config/i3/i3blocks.conf
place "$REPO"/.config/i3/clipboard_fix.sh ~/.config/i3/clipboard_fix.sh 755
for f in "$REPO"/.config/i3/scripts/*; do place "$f" ~/.config/i3/scripts/"$(basename "$f")" 755; done
for f in "$REPO"/.config/i3/blocks/*; do place "$f" ~/.config/i3/blocks/"$(basename "$f")" 755; done

if command -v i3 >/dev/null 2>&1 && ! i3 -C -c ~/.config/i3/config >/dev/null 2>&1; then
    i3 -C -c ~/.config/i3/config >&2 || true
    warn "i3 rejected the new config; your previous one is next to it as config.bak-$STAMP"
fi

place "$REPO"/.config/compton/compton.conf ~/.config/compton/compton.conf
place "$REPO"/.config/picom/picom.conf ~/.config/picom/picom.conf
place "$REPO"/.config/rofi/config ~/.config/rofi/config
place "$REPO"/.config/rofi/themes/contour.rasi ~/.config/rofi/themes/contour.rasi
place "$REPO"/.config/alacritty/alacritty.toml ~/.config/alacritty/alacritty.toml
place "$REPO"/.config/gtk-3.0/settings.ini ~/.config/gtk-3.0/settings.ini

mkdir -p ~/.wallpaper && cp -r "$REPO"/.wallpaper/. ~/.wallpaper/
place "$REPO"/.fehbg ~/.fehbg 755

# Flameshot 14 captures through xdg-desktop-portal, which has no Screenshot
# backend under i3, so the capture never opens. Use the X11 grabber instead.
fs_ini=~/.config/flameshot/flameshot.ini
mkdir -p "$(dirname "$fs_ini")"
if ! grep -q '^useX11LegacyScreenshot=true$' "$fs_ini" 2>/dev/null; then
    if grep -q '^useX11LegacyScreenshot=' "$fs_ini" 2>/dev/null; then
        sed -i 's/^useX11LegacyScreenshot=.*/useX11LegacyScreenshot=true/' "$fs_ini"
    elif grep -q '^\[General\]$' "$fs_ini" 2>/dev/null; then
        sed -i '/^\[General\]$/a useX11LegacyScreenshot=true' "$fs_ini"
    else
        printf '[General]\nuseX11LegacyScreenshot=true\n' >> "$fs_ini"
    fi
    pkill -x flameshot 2>/dev/null || true
fi

place "$REPO"/.Xresources ~/.Xresources
if [ -n "${DISPLAY:-}" ] && command -v xrdb >/dev/null 2>&1; then
    xrdb -merge ~/.Xresources || warn "xrdb could not load ~/.Xresources; it applies at next login"
fi

# ---------------------------------------------------------------- docker
if command -v dockerd >/dev/null 2>&1 || [ -x /usr/sbin/dockerd ]; then
    sudo systemctl enable --now docker >/dev/null 2>&1 || warn "could not enable the docker service"
    if ! id -nG "$USER" | tr ' ' '\n' | grep -qx docker; then
        sudo usermod -aG docker "$USER" && warn "added $USER to the docker group; log out and back in to use docker without sudo"
    fi
fi

# ---------------------------------------------------------------- udev
udev_rule=/etc/udev/rules.d/90-kali-clean-touchpad.rules
if ! cmp -s "$REPO"/system/udev/90-kali-clean-touchpad.rules "$udev_rule"; then
    log "Installing touchpad udev rule"
    sudo install -m 644 "$REPO"/system/udev/90-kali-clean-touchpad.rules "$udev_rule"
    sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=pci --action=add \
        || warn "udev rule installed but not applied; it takes effect after reboot"
fi

# ---------------------------------------------------------------- zsh
if [ ! -d ~/.oh-my-zsh ]; then
    log "Installing oh-my-zsh"
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi
place "$REPO"/.zshrc ~/.zshrc
place "$REPO"/.config/shell/common.sh ~/.config/shell/common.sh
if command -v pipx >/dev/null 2>&1 && ! command -v uploadserver >/dev/null 2>&1 && [ ! -x ~/.local/bin/uploadserver ]; then
    pipx install --quiet uploadserver >/dev/null 2>&1 || warn "pipx install uploadserver failed"
fi
zsh_path="$(command -v zsh || true)"
if [ -n "$zsh_path" ] && [ "$(getent passwd "$USER" | cut -d: -f7)" != "$zsh_path" ]; then
    sudo chsh -s "$zsh_path" "$USER" || warn "could not change login shell to zsh; run: chsh -s $zsh_path"
fi

# ---------------------------------------------------------------- flyline (bash)
FLYLINE_VERSION=v1.11.0
FLYLINE_SHA256=40b30c88aabc8baf23e547af9ffd3388cbfa4b044df1ab53f2ba997a66bf436a
FLYLINE_LIB=~/.local/lib/libflyline.so
if [ "$(uname -m)" != x86_64 ]; then
    warn "Flyline skipped: only the x86_64 build is wired up"
elif [ "$(cat "$FLYLINE_LIB.version" 2>/dev/null)" = "$FLYLINE_VERSION" ] && [ -r "$FLYLINE_LIB" ]; then
    log "Flyline $FLYLINE_VERSION already installed"
else
    log "Installing Flyline $FLYLINE_VERSION"
    tmp="$(mktemp -d)"
    tarball="libflyline-$FLYLINE_VERSION-x86_64-unknown-linux-gnu.tar.gz"
    curl -fL -o "$tmp/$tarball" "https://github.com/HalFrgrd/flyline/releases/download/$FLYLINE_VERSION/$tarball"
    echo "$FLYLINE_SHA256  $tmp/$tarball" | sha256sum -c --quiet -
    tar xzf "$tmp/$tarball" -C "$tmp"
    mkdir -p ~/.local/lib
    install -m 755 "$tmp/libflyline.so.${FLYLINE_VERSION#v}" "$FLYLINE_LIB"
    echo "$FLYLINE_VERSION" > "$FLYLINE_LIB.version"
    rm -rf "$tmp"
fi
place "$REPO"/.config/flyline/init.bash ~/.config/flyline/init.bash
place "$REPO"/.config/flyline/git-prompt.sh ~/.config/flyline/git-prompt.sh 755
touch ~/.bashrc
grep -q '>>> flyline >>>' ~/.bashrc || cat "$REPO"/.config/flyline/bashrc.snippet >> ~/.bashrc

# ---------------------------------------------------------------- tmux
log "Installing tmux config and plugins"
place "$REPO"/.tmux.conf ~/.tmux.conf
if [ -d ~/.tmux/plugins/tpm/.git ]; then
    git -C ~/.tmux/plugins/tpm pull -q --ff-only || warn "could not update TPM"
else
    rm -rf ~/.tmux/plugins/tpm
    git clone -q --depth 1 https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
fi
TMUX_PLUGIN_MANAGER_PATH=~/.tmux/plugins/ ~/.tmux/plugins/tpm/bin/install_plugins >/dev/null \
    || warn "tmux plugins not installed; press Ctrl+Space then i inside tmux"

# ---------------------------------------------------------------- firefox
browser_desktop=""
for d in firefox-esr.desktop firefox.desktop; do
    [ -f /usr/share/applications/$d ] && { browser_desktop=$d; break; }
done

if [ -f ~/.mozilla/firefox/profiles.ini ]; then
    log "Styling Firefox profiles"
    awk -F= '/^Path=/ {print $2}' ~/.mozilla/firefox/profiles.ini | while read -r profile; do
        case "$profile" in /*) dir=$profile ;; *) dir=~/.mozilla/firefox/"$profile" ;; esac
        [ -d "$dir" ] || continue
        place "$REPO"/.config/firefox/chrome/userChrome.css "$dir/chrome/userChrome.css"
        place "$REPO"/.config/firefox/chrome/userContent.css "$dir/chrome/userContent.css"
        touch "$dir/user.js"
        while IFS= read -r line; do
            name=$(sed -n 's/^user_pref("\([^"]*\)".*/\1/p' <<< "$line")
            [ -n "$name" ] || continue
            grep -qF "user_pref(\"$name\"" "$dir/user.js" || echo "$line" >> "$dir/user.js"
        done < "$REPO"/.config/firefox/user.js
    done
else
    warn "no Firefox profile yet: open Firefox once, close it, then re-run this script to apply the styling"
fi

if [ -n "$browser_desktop" ]; then
    xdg-settings set default-web-browser "$browser_desktop" 2>/dev/null || true
    xdg-mime default "$browser_desktop" x-scheme-handler/http x-scheme-handler/https text/html 2>/dev/null || true
fi

# ---------------------------------------------------------------- finish
if [ -n "${DISPLAY:-}" ] && command -v i3-msg >/dev/null 2>&1 && i3-msg -t get_version >/dev/null 2>&1; then
    i3-msg reload >/dev/null && log "Reloaded the running i3"
fi

echo
if [ "${#WARNINGS[@]}" -gt 0 ]; then
    echo "Finished with warnings:"
    printf '  - %s\n' "${WARNINGS[@]}"
else
    echo "Done."
fi
echo "Log out and pick i3 on the login screen (or reboot). Restart Firefox for its styling."

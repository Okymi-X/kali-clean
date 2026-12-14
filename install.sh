#!/bin/bash
set -e

if [ "$EUID" -eq 0 ]; then
    echo "Run as your normal user, not root."
    exit 1
fi

REPO="$(cd "$(dirname "$0")" && pwd)"

sudo apt-get update && sudo apt-get upgrade -y

sudo apt-get install -y wget curl git zsh thunar jq x11-utils unzip fontconfig \
    arandr flameshot arc-theme feh i3blocks i3status lxappearance rofi unclutter \
    compton papirus-icon-theme imagemagick alacritty firefox-esr \
    zsh-autosuggestions zsh-syntax-highlighting i3 i3lock xdotool tmux xclip

mkdir -p ~/.local/share/fonts
tmp="$(mktemp -d)"
curl -fL -o "$tmp/geist.zip" https://github.com/vercel/geist-font/releases/download/v1.9.2/geist-font-v1.9.2.zip
unzip -qo "$tmp/geist.zip" -d "$tmp"
mkdir -p ~/.local/share/fonts/GeistMono
cp "$tmp"/geist-font/GeistMono/ttf/*.ttf ~/.local/share/fonts/GeistMono/
rm -rf "$tmp"
fc-cache -f

mkdir -p ~/.config/i3/scripts ~/.config/i3/blocks ~/.cache/i3
mkdir -p ~/.config/compton ~/.config/picom ~/.config/rofi/themes
mkdir -p ~/.config/alacritty ~/.config/gtk-3.0

cp "$REPO"/.config/i3/config ~/.config/i3/config
cp "$REPO"/.config/i3/i3blocks.conf ~/.config/i3/i3blocks.conf
cp "$REPO"/.config/i3/clipboard_fix.sh ~/.config/i3/clipboard_fix.sh
cp "$REPO"/.config/i3/scripts/*.sh ~/.config/i3/scripts/
cp "$REPO"/.config/i3/blocks/* ~/.config/i3/blocks/
chmod +x ~/.config/i3/clipboard_fix.sh ~/.config/i3/scripts/* ~/.config/i3/blocks/*

cp "$REPO"/.config/compton/compton.conf ~/.config/compton/compton.conf
cp "$REPO"/.config/picom/picom.conf ~/.config/picom/picom.conf
cp "$REPO"/.config/rofi/config ~/.config/rofi/config
cp "$REPO"/.config/rofi/themes/contour.rasi ~/.config/rofi/themes/contour.rasi
cp "$REPO"/.config/alacritty/alacritty.toml ~/.config/alacritty/alacritty.toml
cp "$REPO"/.config/gtk-3.0/settings.ini ~/.config/gtk-3.0/settings.ini

mkdir -p ~/.wallpaper && cp -r "$REPO"/.wallpaper/. ~/.wallpaper/
cp "$REPO"/.fehbg ~/.fehbg
chmod +x ~/.fehbg

if [ ! -d ~/.oh-my-zsh ]; then
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi
[ -f ~/.zshrc ] && cp ~/.zshrc ~/.zshrc.bak
cp "$REPO"/.zshrc ~/.zshrc
FLYLINE_VERSION=v1.11.0
FLYLINE_SHA256=40b30c88aabc8baf23e547af9ffd3388cbfa4b044df1ab53f2ba997a66bf436a
if [ "$(uname -m)" = x86_64 ]; then
    tmp="$(mktemp -d)"
    tarball="libflyline-$FLYLINE_VERSION-x86_64-unknown-linux-gnu.tar.gz"
    curl -fL -o "$tmp/$tarball" "https://github.com/HalFrgrd/flyline/releases/download/$FLYLINE_VERSION/$tarball"
    echo "$FLYLINE_SHA256  $tmp/$tarball" | sha256sum -c -
    tar xzf "$tmp/$tarball" -C "$tmp"
    mkdir -p ~/.local/lib ~/.config/flyline
    install -m 755 "$tmp/libflyline.so.${FLYLINE_VERSION#v}" ~/.local/lib/libflyline.so
    rm -rf "$tmp"
    cp "$REPO"/.config/flyline/init.bash ~/.config/flyline/init.bash
    touch ~/.bashrc
    grep -q '>>> flyline >>>' ~/.bashrc || cat "$REPO"/.config/flyline/bashrc.snippet >> ~/.bashrc
else
    echo "Flyline: no x86_64 CPU, skipped."
fi

[ -f ~/.tmux.conf ] && cp ~/.tmux.conf ~/.tmux.conf.bak
cp "$REPO"/.tmux.conf ~/.tmux.conf
[ -d ~/.tmux/plugins/tpm ] || git clone --depth 1 https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
~/.tmux/plugins/tpm/bin/install_plugins || true

[ "$SHELL" = "$(command -v zsh)" ] || chsh -s "$(command -v zsh)"

if [ -f ~/.mozilla/firefox/profiles.ini ]; then
    awk -F= '/^Path=/ {print $2}' ~/.mozilla/firefox/profiles.ini | while read -r profile; do
        dir=~/.mozilla/firefox/"$profile"
        [ -d "$dir" ] || continue
        mkdir -p "$dir/chrome"
        cp "$REPO"/.config/firefox/chrome/userChrome.css "$dir/chrome/"
        cp "$REPO"/.config/firefox/chrome/userContent.css "$dir/chrome/"
        touch "$dir/user.js"
        while IFS= read -r line; do
            name=$(echo "$line" | sed -n 's/^user_pref("\([^"]*\)".*/\1/p')
            [ -n "$name" ] || continue
            grep -q "user_pref(\"$name\"" "$dir/user.js" || echo "$line" >> "$dir/user.js"
        done < "$REPO"/.config/firefox/user.js
    done
else
    echo "No Firefox profile yet: open Firefox once, close it, then re-run this script to apply the styling."
fi

xdg-settings set default-web-browser firefox-esr.desktop || true
xdg-mime default firefox-esr.desktop x-scheme-handler/http x-scheme-handler/https text/html

echo
echo "Done. Reboot, then pick i3 from the session menu on the login screen."
echo "Restart Firefox to pick up the chrome styling."

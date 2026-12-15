export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git)
source $ZSH/oh-my-zsh.sh

if [ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]; then
    . /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
    ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=244'
fi

if [ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]; then
    . /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
    ZSH_HIGHLIGHT_HIGHLIGHTERS=(main brackets pattern)
    ZSH_HIGHLIGHT_STYLES[default]=none
fi

# Aliases and functions shared with Bash (tmux and plain terminals alike).
[ -r ~/.config/shell/common.sh ] && . ~/.config/shell/common.sh

_i3_track_pwd() { print -r -- "$PWD" > ~/.cache/i3/last_pwd 2>/dev/null }
autoload -Uz add-zsh-hook
add-zsh-hook chpwd _i3_track_pwd
_i3_track_pwd

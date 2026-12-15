# Flyline is a Bash loadable builtin. Keep its setup isolated so that removing
# this source line restores the stock Kali Bash prompt.
if ! declare -p FLYLINE_LIBRARY >/dev/null 2>&1; then
    FLYLINE_LIBRARY="$HOME/.local/lib/libflyline.so"
fi

if [[ ! -r "$FLYLINE_LIBRARY" ]]; then
    printf 'flyline: library not found: %s\n' "$FLYLINE_LIBRARY" >&2
    return
fi

if [[ $(type -t flyline) != builtin ]]; then
    enable -f "$FLYLINE_LIBRARY" flyline || return
fi

__flyline_theme_color() {
    local colour
    colour=$(omarchy-theme-color "$1" 2>/dev/null) || colour=$2
    [[ $colour =~ ^#[[:xdigit:]]{6}$ ]] || colour=$2
    printf '%s' "$colour"
}

FLYLINE_BACKGROUND=$(__flyline_theme_color background '#1a1b26')
FLYLINE_FOREGROUND=$(__flyline_theme_color foreground '#a9b1d6')
FLYLINE_ACCENT=$(__flyline_theme_color accent '#7aa2f7')
FLYLINE_RED=$(__flyline_theme_color red '#f7768e')
FLYLINE_GREEN=$(__flyline_theme_color green '#9ece6a')
FLYLINE_YELLOW=$(__flyline_theme_color yellow '#e0af68')
FLYLINE_MAGENTA=$(__flyline_theme_color magenta '#ad8ee6')
FLYLINE_CYAN=$(__flyline_theme_color cyan '#449dab')
FLYLINE_MUTED=$(__flyline_theme_color muted '#414868')
FLYLINE_SELECTION=$(__flyline_theme_color selection '#292e42')

__flyline_hex_to_rgb() {
    local hex=${1#\#}
    printf '%d;%d;%d' "0x${hex:0:2}" "0x${hex:2:2}" "0x${hex:4:2}"
}

FLYLINE_ACCENT_RGB=$(__flyline_hex_to_rgb "$FLYLINE_ACCENT")
FLYLINE_CYAN_RGB=$(__flyline_hex_to_rgb "$FLYLINE_CYAN")
FLYLINE_GREEN_RGB=$(__flyline_hex_to_rgb "$FLYLINE_GREEN")
FLYLINE_RED_RGB=$(__flyline_hex_to_rgb "$FLYLINE_RED")
FLYLINE_MAGENTA_RGB=$(__flyline_hex_to_rgb "$FLYLINE_MAGENTA")
FLYLINE_MUTED_RGB=$(__flyline_hex_to_rgb "$FLYLINE_MUTED")
unset -f __flyline_theme_color __flyline_hex_to_rgb

# Preserve the useful history accumulated in Zsh while Bash becomes the
# interactive shell. New Bash commands are appended immediately as well.
if [[ -z "${__FLYLINE_ZSH_HISTORY_LOADED:-}" && -r "$HOME/.zsh_history" ]]; then
    flyline --load-zsh-history "$HOME/.zsh_history"
    __FLYLINE_ZSH_HISTORY_LOADED=1
fi
HISTCONTROL=ignoreboth:erasedups
HISTSIZE=50000
HISTFILESIZE=100000
shopt -s histappend cmdhist
PROMPT_COMMAND='history -a; history -n'

# Pipx installs some executables without registering their native completion
# definitions. Avoid preloading NetExec/nxc argcomplete here: it starts Python
# during completion and makes inline suggestions pause while typing those tools.
complete -r nxc netexec NetExec 2>/dev/null || true
for __flyline_completion in \
    bloodyAD bloodyad certipy certipy-ad \
    zeek pipx htb htbx \
    AD-miner pre2k sccmhunter.py paramspider odoomap krb-handler \
    gMSADumper.py getnthash.py gets4uticket.py gettgtpkinit.py \
    targetedKerberoast.py krbrelayx.py addspn.py dnstool.py printerbug.py \
    checkov netexec NetExec nxc plumhound vol volshell; do
    __flyline_completion_path="$HOME/.local/share/bash-completion/completions/$__flyline_completion"
    [[ -r "$__flyline_completion_path" ]] && . "$__flyline_completion_path"
done
unset __flyline_completion __flyline_completion_path

# Follow the active Omarchy palette when present; the fallbacks apply elsewhere.
flyline --set-frame-rate 20 \
    --show-animations false \
    --send-shell-integration-codes only-prompt-pos
flyline set-style --default-theme dark \
    "normal-text=$FLYLINE_FOREGROUND" \
    "recognised-command=bold $FLYLINE_CYAN" \
    "unrecognised-command=bold $FLYLINE_RED" \
    "bash-reserved=bold $FLYLINE_MAGENTA" \
    "single-quoted-text=$FLYLINE_GREEN" \
    "double-quoted-text=$FLYLINE_YELLOW" \
    "env-var=bold $FLYLINE_ACCENT" \
    "comment=italic $FLYLINE_MUTED" \
    "secondary-text=$FLYLINE_MUTED" \
    "inline-suggestion=italic $FLYLINE_MUTED" \
    "opening-and-closing-pair=bold $FLYLINE_ACCENT" \
    "matching-char=bold $FLYLINE_BACKGROUND on $FLYLINE_YELLOW" \
    "selected-text=bold $FLYLINE_BACKGROUND on $FLYLINE_ACCENT"
if [[ "${TERM,,}:${TERM_PROGRAM,,}" == *kitty* || -n "${TMUX:-}" ]]; then
    # Kitty and tmux need the native cursor for reliable prompt-state detection.
    flyline set-cursor --backend terminal
else
    flyline set-cursor \
        --backend flyline \
        --style "$FLYLINE_ACCENT" \
        --effect fade \
        --effect-easing in-out-sine \
        --interpolate 18 \
        --interpolate-easing out-cubic
fi
# Keep Backspace/Delete to one character; Ctrl+Backspace/Delete handles words.
flyline editor \
    --auto-close-chars false \
    --show-inline-history true \
    --select-with-mouse true
flyline suggestions \
    --auto-suggest true \
    --use-flycomp true \
    --sort-order mtime \
    --num-suggestion-rows 6 \
    --flycomp-blacklist nxc netexec NetExec
flyline suggestions set-fuzzy-mode all
if [[ -n "${TMUX:-}" ]]; then
    # Inside tmux, tmux owns the mouse: wheel scroll, drag-to-copy and clicks
    # must reach tmux copy mode instead of being captured by the prompt.
    flyline mouse --mode disabled --change-shape false
    flyline editor --select-with-mouse false
else
    flyline mouse --mode smart --change-shape true
fi

# Asynchronous Git state and command duration keep the prompt informative
# without making large repositories delay the next command.
if command -v starship >/dev/null 2>&1; then
    flyline create-prompt-widget custom \
        --name FLYLINE_GIT \
        --command 'starship module git_branch' \
        --placeholder prev
else
    flyline create-prompt-widget custom \
        --name FLYLINE_GIT \
        --command /usr/bin/true
fi
flyline create-prompt-widget last-command-duration \
    --name FLYLINE_LAST_COMMAND_DURATION

__flyline_update_prompt() {
    local last_status=$?
    local prompt_mark prompt_colour

    history -a
    history -n

    if (( last_status == 0 )); then
        prompt_mark='$'
        prompt_colour="\\[\\e[1;38;2;${FLYLINE_GREEN_RGB}m\\]"
    else
        prompt_mark="!${last_status} $"
        prompt_colour="\\[\\e[1;38;2;${FLYLINE_RED_RGB}m\\]"
    fi

    PS1="\\[\\e[38;2;${FLYLINE_ACCENT_RGB}m\\]╭─[\\[\\e[1;38;2;${FLYLINE_CYAN_RGB}m\\]\\u@\\h\\[\\e[38;2;${FLYLINE_ACCENT_RGB}m\\]]─[\\[\\e[1;38;2;${FLYLINE_MAGENTA_RGB}m\\]\\w\\[\\e[38;2;${FLYLINE_ACCENT_RGB}m\\]]\\[\\e[0m\\] FLYLINE_GIT\\n\\[\\e[38;2;${FLYLINE_ACCENT_RGB}m\\]╰─${prompt_colour}${prompt_mark}\\[\\e[0m\\] "
}

# Flyline supports a right prompt and transient prompts directly.
RPS1="\\[\\e[38;2;${FLYLINE_MUTED_RGB}m\\]\\D{%H:%M} · FLYLINE_LAST_COMMAND_DURATION\\[\\e[0m\\]\\n"
PS1_FILL="\\[\\e[38;2;${FLYLINE_MUTED_RGB}m\\]─\\[\\e[0m\\]"
PS1_FINAL="\\[\\e[38;2;${FLYLINE_GREEN_RGB}m\\]$\\[\\e[0m\\] "
RPS1_FINAL=''
PS1_FILL_FINAL=''
PROMPT_COMMAND=(__flyline_update_prompt)

# Aliases and functions shared with zsh.
[[ -r "$HOME/.config/shell/common.sh" ]] && . "$HOME/.config/shell/common.sh"

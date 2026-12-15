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

# Tab completion for the per-user security tools (pipx/go/cargo). flycomp cannot
# parse their Python/Go --help, so without help they fall back to filenames.
# Two sources cover every tool:
#   1. argcomplete tools (certipy, nxc/netexec, checkov) get full completion -
#      subcommands, flags and values - from their own engine.
#   2. every other per-user tool gets option completion from _kc_opts, which
#      reads the tool's --help on demand and offers BOTH single-dash (-just-dc,
#      impacket and Go flags) and double-dash (--domain) options.
# Load bash-completion first so system commands (git, apt, ...) keep their specs.
if ! type _get_comp_words_by_ref >/dev/null 2>&1; then
    for __flyline_bc in /usr/share/bash-completion/bash_completion /etc/bash_completion; do
        [[ -r "$__flyline_bc" ]] && . "$__flyline_bc" && break
    done
    unset __flyline_bc
fi

# Complete a tool's options (single- and double-dash) from its --help; fall back
# to filenames for positional words. The help run is guarded by a timeout and
# only happens when the current word starts with '-', so a plain argument never
# executes the tool.
_kc_opts() {
    local cur prev words cword split
    _init_completion -s 2>/dev/null || { cur=${COMP_WORDS[COMP_CWORD]}; words=("${COMP_WORDS[@]}"); }
    if [[ $cur == -* ]]; then
        local opts
        opts=$( timeout 5 "${words[0]}" --help 2>&1 \
                | grep -oE -- '(^|[[:space:]])-{1,2}[A-Za-z][A-Za-z0-9_-]*' \
                | sed 's/^[[:space:]]*//' | sort -u )
        COMPREPLY=($(compgen -W "$opts" -- "$cur"))
    else
        COMPREPLY=($(compgen -f -- "$cur"))
    fi
}

# argcomplete tools must be named explicitly: pipx wrappers carry no
# PYTHON_ARGCOMPLETE_OK marker, so support cannot be auto-detected, and
# registering a tool that does NOT use argcomplete would execute it on Tab.
# This list is only the tools confirmed to drive argcomplete. Everything else
# falls through to the safe _kc_opts step below. register-python-argcomplete
# costs one Python exec per tool, so the specs are cached and reused.
__flyline_ac_cache="$HOME/.cache/flyline/argcomplete.bash"
if command -v register-python-argcomplete >/dev/null 2>&1 && [[ ! -s "$__flyline_ac_cache" ]]; then
    mkdir -p "${__flyline_ac_cache%/*}"
    {
        for __flyline_n in nxc netexec certipy certipy-ad checkov; do
            register-python-argcomplete "$__flyline_n" 2>/dev/null
        done
    } >"$__flyline_ac_cache" 2>/dev/null
fi
[[ -s "$__flyline_ac_cache" ]] && . "$__flyline_ac_cache"
unset __flyline_ac_cache __flyline_n

# Apply _kc_opts to every per-user tool (pipx ~/.local/bin, Go ~/go/bin, Cargo
# ~/.cargo/bin) and to common Go/offensive CLIs Kali ships in /usr/bin without a
# completion spec, skipping anything that already has one (argcomplete above,
# bash-completion, Git, ...).
# A plain loop (no pipe) so each `complete` lands in THIS shell, not a subshell.
__flyline_extra="nuclei httpx naabu katana dnsx subfinder ffuf gobuster feroxbuster amass dalfox gowitness"
for __flyline_d in "$HOME/.local/bin" "$HOME/go/bin" "$HOME/.cargo/bin"; do
    [[ -d "$__flyline_d" ]] || continue
    for __flyline_t in "$__flyline_d"/*; do
        [[ -f "$__flyline_t" ]] || continue
        __flyline_n=${__flyline_t##*/}
        complete -p "$__flyline_n" >/dev/null 2>&1 || complete -F _kc_opts "$__flyline_n"
    done
done
for __flyline_e in $__flyline_extra; do
    command -v "$__flyline_e" >/dev/null 2>&1 || continue
    complete -p "$__flyline_e" >/dev/null 2>&1 || complete -F _kc_opts "$__flyline_e"
done
unset __flyline_extra __flyline_d __flyline_e __flyline_t __flyline_n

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
# Use the terminal's own cursor everywhere. Flyline's animated cursor renders a
# blue accent bar that leaves a trailing streak across redraws (the "blue line").
flyline set-cursor --backend terminal
# Keep Backspace/Delete to one character; Ctrl+Backspace/Delete handles words.
flyline editor \
    --auto-close-chars false \
    --show-inline-history true \
    --select-with-mouse true
flyline suggestions \
    --auto-suggest true \
    --use-flycomp true \
    --sort-order mtime \
    --num-suggestion-rows 6
# Turn on flycomp synthesis so Tab completes commands, subcommands and options
# (git checkout, ls --all, ...) instead of only filenames. It parses man pages
# or `cmd --help` under a bwrap sandbox and caches the result, so the first
# completion of a command is slower and the rest are instant.
flyline suggestions flycomp \
    --enabled true \
    --strategy man-page-then-run-help \
    --timeout-ms 8000 \
    --output-dir "$HOME/.cache/flyline/flycomp"
flyline suggestions set-fuzzy-mode all
if [[ -n "${TMUX:-}" ]]; then
    # Inside tmux, tmux owns the mouse: wheel scroll, drag-to-copy and clicks
    # must reach tmux copy mode instead of being captured by the prompt.
    flyline mouse --mode disabled --change-shape false
    flyline editor --select-with-mouse false
else
    flyline mouse --mode smart --change-shape true
fi

# Keep the simple robbyrussell prompt (what zsh shows), computed asynchronously
# so large repositories do not delay the next command. The prompt look does not
# change; Flyline only adds its line editor, history and autosuggestions.
flyline create-prompt-widget custom \
    --name FLYLINE_GIT \
    --command "$HOME/.config/flyline/git-prompt.sh"

__flyline_update_prompt() {
    local last_status=$?
    local arrow_colour

    history -a
    history -n

    # Bold green arrow after success, bold red after a failed command.
    if (( last_status == 0 )); then
        arrow_colour="\\[\\e[1;32m\\]"
    else
        arrow_colour="\\[\\e[1;31m\\]"
    fi

    # robbyrussell: coloured arrow, cyan basename, then the git segment.
    PS1="${arrow_colour}➜\\[\\e[0m\\]  \\[\\e[36m\\]\\W\\[\\e[0m\\] FLYLINE_GIT "
}

# Single-line prompt: no right prompt, no fill, no transient rewrite.
RPS1=''
PS1_FILL=''
PS1_FINAL=''
RPS1_FINAL=''
PS1_FILL_FINAL=''
PROMPT_COMMAND=(__flyline_update_prompt)

# Aliases and functions shared with zsh.
[[ -r "$HOME/.config/shell/common.sh" ]] && . "$HOME/.config/shell/common.sh"

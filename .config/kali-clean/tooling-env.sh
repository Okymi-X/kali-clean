# kali-clean tooling environment. Sourced by ~/.bashrc and ~/.zshrc.
# Per-user tool dirs go first so pipx/uv/go/cargo builds win over Kali's
# packaged copies in /usr/bin. Re-sourcing never duplicates entries.
export GOPATH="${GOPATH:-$HOME/go}"
export CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}"
export PIPX_HOME="${PIPX_HOME:-$HOME/.local/share/pipx}"
export PIPX_BIN_DIR="${PIPX_BIN_DIR:-$HOME/.local/bin}"
export UV_TOOL_BIN_DIR="${UV_TOOL_BIN_DIR:-$HOME/.local/bin}"
export npm_config_prefix="${npm_config_prefix:-$HOME/.local}"
export DOTNET_ROOT="${DOTNET_ROOT:-$HOME/.dotnet}"
export DOTNET_CLI_TELEMETRY_OPTOUT=1

__kc_path=$PATH
for __kc_dir in "$DOTNET_ROOT" "$CARGO_HOME/bin" "$GOPATH/bin" "$HOME/.local/bin"; do
    __kc_path=":$__kc_path:"
    __kc_path=${__kc_path//:$__kc_dir:/:}
    __kc_path=${__kc_path#:}; __kc_path=${__kc_path%:}
    __kc_path="$__kc_dir:$__kc_path"
done
export PATH=$__kc_path
unset __kc_path __kc_dir

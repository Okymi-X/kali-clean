#!/bin/bash
# Security tooling for Kali, mirroring the Omarchy workstation: pipx, uv, Go,
# cargo and npm tools installed per user, ahead of Kali's packaged copies.
# Separate from install.sh (desktop). Safe to re-run: installed tools are skipped.
#
#   ./tooling.sh                 env + clean + install everything
#   ./tooling.sh --dry-run       show what would happen, change nothing
#   ./tooling.sh --yes           do not ask before removing Kali packages
#   ./tooling.sh --skip-clean    keep Kali's packaged copies of the tools
#   ./tooling.sh --only pipx     run one phase: env clean pipx uv go cargo npm
#   ./tooling.sh --upgrade       upgrade tools that are already installed
set -uo pipefail

DRY=0 YES=0 SKIP_CLEAN=0 UPGRADE=0 ONLY=""
while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY=1 ;;
        --yes) YES=1 ;;
        --skip-clean) SKIP_CLEAN=1 ;;
        --upgrade) UPGRADE=1 ;;
        --only) ONLY=${2:-}; shift ;;
        -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done
case "$ONLY" in ""|env|clean|pipx|uv|go|cargo|npm) ;; *) echo "--only takes: env clean pipx uv go cargo npm" >&2; exit 2 ;; esac

if [ "$EUID" -eq 0 ]; then
    echo "Run as your normal user, not root." >&2
    exit 1
fi

REPO="$(cd "$(dirname "$0")" && pwd)"
FAILED=()
APT=(sudo env DEBIAN_FRONTEND=noninteractive apt-get -y -o DPkg::Lock::Timeout=300)

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '    \033[32mok\033[0m %s\n' "$*"; }
skip() { printf '    \033[90m--\033[0m %s\n' "$*"; }
fail() { printf '    \033[31m!!\033[0m %s\n' "$*" >&2; FAILED+=("$*"); }
run()  { if [ "$DRY" -eq 1 ]; then echo "    would run: $*"; else "$@"; fi; }
want() { [ -z "$ONLY" ] || [ "$ONLY" = "$1" ]; }
pkg_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q '^install ok installed$'; }

# ============================================================== tool lists
# pipx: "venv-name|spec|python|injected,packages". Empty python = system python.
PIPX_TOOLS=(
    "aardwolf|aardwolf||"
    "ad-miner|git+https://github.com/AD-Security/AD_Miner.git||"
    "adidnsdump|adidnsdump||"
    "angr-management|angr-management||"
    "aqtinstall|aqtinstall||"
    "argcomplete|argcomplete||"
    "arjun|arjun||"
    "awscli|awscli||"
    "awscli-local|awscli-local||"
    "bandit|bandit||"
    "bloodhound-ce|bloodhound-ce||"
    "bloodyad|bloodyad||"
    "bofhound|bofhound||"
    "boofuzz|boofuzz||"
    "btlejack|btlejack||"
    "certipy|certipy||"
    "certipy-ad|certipy-ad||"
    "certsync|certsync||"
    "checkov|checkov||"
    "coercer|coercer||"
    "defaultcreds-cheat-sheet|defaultcreds-cheat-sheet||"
    "detect-secrets|detect-secrets||"
    "dirsearch|dirsearch||"
    "dnsrecon|dnsrecon||"
    "donpapi|donpapi|3.12|"
    "dploot|dploot||"
    "evil-winrm-py|evil-winrm-py||"
    "fierce|fierce||"
    "flare-capa|flare-capa||"
    "flare-floss|flare-floss||"
    "flask-unsign|flask-unsign||"
    "frida-tools|frida-tools||"
    "gmsadumper-runner|src:https://github.com/micahvandeusen/gMSADumper.git||"
    "h8mail|h8mail||"
    "hekatomb|hekatomb||"
    "holehe|holehe||"
    "htbx|htbx||"
    "impacket|impacket||pcapy-ng"
    "knowsmore|knowsmore||"
    "krb-handler|git+https://github.com/Okymi-X/KRB_Handler.git||"
    "krbrelayx-runner|src:https://github.com/dirkjanm/krbrelayx.git||"
    "ldapdomaindump|ldapdomaindump||"
    "ldeep|ldeep||"
    "lsassy|lsassy||"
    "maigret|maigret||"
    "man-spider|man-spider||"
    "masky|masky||"
    "mitm6|mitm6||"
    "mitmproxy|mitmproxy||"
    "mobsfscan|mobsfscan||"
    "msldap|msldap||"
    "name-that-hash|name-that-hash||"
    "netexec|git+https://github.com/Pennyw0rth/NetExec||"
    "objection|objection||"
    "odoomap|git+https://github.com/MohamedKarrab/odoomap.git||"
    "oletools|oletools||"
    "paramspider|git+https://github.com/devanshbatham/ParamSpider.git||"
    "penelope-shell-handler|penelope-shell-handler||"
    "pip-audit|pip-audit||"
    "pkinittools-runner|src:https://github.com/dirkjanm/PKINITtools.git||"
    "plumhound|plumhound||"
    "powerview|powerview||"
    "pre2k|git+https://github.com/garrettfoster13/pre2k.git||"
    "prowler|prowler||"
    "pwncat-cs|pwncat-cs|3.11|setuptools"
    "pwntools|pwntools||"
    "pypykatz|pypykatz||"
    "python-snap7|python-snap7||"
    "pywal16|pywal16||"
    "pywerview|pywerview||"
    "pywhisker|pywhisker||"
    "regipy|regipy||click,tabulate"
    "roadrecon|roadrecon||"
    "roadtx|roadtx||"
    "ropgadget|ropgadget||"
    "ropper|ropper||"
    "sccmhunter|git+https://github.com/garrettfoster13/sccmhunter.git||"
    "semgrep|semgrep||"
    "sherlock-project|sherlock-project||"
    "shodan|shodan||"
    "sigma-cli|sigma-cli||"
    "smbmap|smbmap||"
    "smtp-user-enum|smtp-user-enum||"
    "socialscan|socialscan||"
    "sprayhound|sprayhound||setuptools"
    "sqlmap|sqlmap||"
    "ssh-audit|ssh-audit||"
    "sslyze|sslyze||"
    "stegcracker|stegcracker||"
    "stegoveritas|stegoveritas||"
    "targetedkerberoast-runner|src:https://github.com/ShutdownRepo/targetedKerberoast.git||"
    "trevorspray|trevorspray||"
    "updog|updog||"
    "uro|uro||"
    "visidata|visidata||"
    "volatility3|volatility3||"
    "wafw00f|wafw00f||"
    "wesng|wesng||"
    "wfuzz|git+https://github.com/xmendez/wfuzz.git@v3.1.1|3.11|setuptools"
)

# uv: "tool-name|spec|extra --with packages"
UV_TOOLS=(
    "analyzemft|analyzemft|"
    "aorta|git+https://github.com/0xNDI/aorta|"
    "aorta-dc|git+https://github.com/0xNDI/aorta-dc|"
    "dfir-unfurl|dfir-unfurl|"
    "dissect-target|dissect-target|dissect"
    "google-colab-cli|google-colab-cli|keyrings-alt"
    "peepdf-3|peepdf-3|"
    "plaso|plaso|"
    "pyhindsight|pyhindsight|"
    "serena-agent|git+https://github.com/oraios/serena@v2.1.0|"
    "usbrip|usbrip|"
)

GO_TOOLS=(
    github.com/tomnomnom/assetfinder
    github.com/dwisiswant0/crlfuzz/cmd/crlfuzz
    github.com/projectdiscovery/dnsx/cmd/dnsx
    github.com/lc/gau/v2/cmd/gau
    github.com/projectdiscovery/httpx/cmd/httpx
    github.com/projectdiscovery/katana/cmd/katana
    github.com/kubecolor/kubecolor
    github.com/Emoe/kxss
    github.com/sigstore/rekor/cmd/rekor-cli
    github.com/tomnomnom/waybackurls
)

CARGO_TOOLS=(cargo-audit kdbx rusthound-ce vecgrep wasm-bindgen-cli)

NPM_TOOLS=(@vegamo/deepcode-cli agent-browser apk-mitm ccusage npm-audit-html vercel webhook-cli)

# Kali packages that ship older copies of the tools above. Only these are ever
# removed, and only when nothing outside this list (other than kali-linux-*
# metapackages) would go with them.
KALI_DUPLICATES=(
    python3-impacket impacket-scripts netexec crackmapexec bloodhound.py certipy-ad
    coercer pypykatz lsassy ldapdomaindump mitm6 smbmap sprayhound pywerview
    bloodyad python3-pwntools ropper sqlmap dirsearch wfuzz dnsrecon fierce wafw00f
    sslyze ssh-audit mitmproxy sherlock maigret h8mail holehe arjun updog wesng
    stegcracker python3-oletools volatility3 dnsx httpx-toolkit katana
    getallurls waybackurls assetfinder trufflehog-legacy rusthound-ce
)

# ============================================================== env
phase_env() {
    log "Build dependencies"
    local deps=(build-essential pkg-config git curl ca-certificates unzip python3-dev python3-venv
                libffi-dev libssl-dev libkrb5-dev libpcap-dev libxml2-dev libxslt1-dev libjpeg-dev
                zlib1g-dev libsqlite3-dev pipx golang-go nodejs npm)
    local missing=()
    for p in "${deps[@]}"; do pkg_installed "$p" || missing+=("$p"); done
    if [ "${#missing[@]}" -gt 0 ]; then
        run "${APT[@]}" update
        run "${APT[@]}" install --no-install-recommends "${missing[@]}" || fail "apt: ${missing[*]}"
    else
        skip "all build dependencies present"
    fi

    log "uv"
    if [ -x ~/.local/bin/uv ] || command -v uv >/dev/null 2>&1; then
        skip "uv $(uv --version 2>/dev/null | awk '{print $2}')"
    else
        run sh -c 'curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh' || fail "uv"
    fi

    log "Rust (rustup, per user)"
    if [ -x ~/.cargo/bin/cargo ]; then
        skip "cargo $(~/.cargo/bin/cargo --version | awk '{print $2}')"
    else
        run sh -c "curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path --profile minimal" || fail "rustup"
    fi

    log "PATH"
    # Per-user tool dirs first so they win over Kali's /usr/bin copies.
    local envfile=~/.config/kali-clean/tooling-env.sh
    if [ "$DRY" -eq 0 ]; then
        mkdir -p "$(dirname "$envfile")"
        cp "$REPO"/.config/kali-clean/tooling-env.sh "$envfile"
        for rc in ~/.bashrc ~/.zshrc; do
            [ -f "$rc" ] || continue
            grep -q 'kali-clean/tooling-env.sh' "$rc" \
                || printf '\n# kali-clean tooling PATH\n[ -r ~/.config/kali-clean/tooling-env.sh ] && . ~/.config/kali-clean/tooling-env.sh\n' >> "$rc"
        done
    fi
    ok "$envfile (sourced from ~/.bashrc and ~/.zshrc)"

    log "Python interpreters pipx needs (via uv)"
    for v in 3.11 3.12; do
        if uv python find "$v" >/dev/null 2>&1; then skip "python $v"; else run uv python install "$v" || fail "python $v"; fi
    done
}

# ============================================================== clean
phase_clean() {
    [ "$SKIP_CLEAN" -eq 1 ] && { skip "clean skipped (--skip-clean)"; return; }
    log "Kali packages duplicated by the per-user tools"
    local present=()
    for p in "${KALI_DUPLICATES[@]}"; do pkg_installed "$p" && present+=("$p"); done
    if [ "${#present[@]}" -eq 0 ]; then skip "none installed"; return; fi
    echo "    installed: ${present[*]}"

    # Simulate first and refuse if apt wants to take anything else with them.
    local removes extra=()
    removes=$(apt-get -s remove "${present[@]}" 2>/dev/null | awk '/^Remv/ {print $2}')
    for r in $removes; do
        [[ " ${present[*]} " == *" $r "* || $r == kali-linux-* ]] || extra+=("$r")
    done
    if [ "${#extra[@]}" -gt 0 ]; then
        fail "clean aborted: removing them would also remove ${extra[*]}"
        return
    fi
    if [ "$DRY" -eq 1 ]; then echo "    would remove: $removes"; return; fi
    if [ "$YES" -eq 0 ]; then
        read -r -p "    Remove these packages? [y/N] " answer
        [[ $answer =~ ^[Yy]$ ]] || { skip "kept"; return; }
    fi
    "${APT[@]}" remove "${present[@]}" && ok "removed ${#present[@]} packages" || fail "apt remove"
}

# ============================================================== installers
pipx_python() { [ -n "$1" ] && uv python find "$1" 2>/dev/null; }

install_pipx() {
    local name spec py inject venv pyarg=() src
    for entry in "${PIPX_TOOLS[@]}"; do
        IFS='|' read -r name spec py inject <<< "$entry"
        venv=~/.local/share/pipx/venvs/$name
        if [ -d "$venv" ]; then
            if [ "$UPGRADE" -eq 1 ]; then run pipx upgrade "$name" >/dev/null && ok "$name upgraded" || fail "pipx upgrade $name"
            else skip "$name"; fi
            continue
        fi
        if [[ $spec == src:* ]]; then
            # Upstream repo plus the setup.py wrapper kept in tooling/runners/.
            src=~/.local/src/$(basename "${spec#src:}" .git)
            [ -d "$src/.git" ] || run git clone -q --depth 1 "${spec#src:}" "$src" || { fail "clone $name"; continue; }
            run cp "$REPO/tooling/runners/$(basename "$src")/setup.py" "$src/setup.py"
            spec=$src
        fi
        pyarg=()
        if [ -n "$py" ]; then
            local pybin; pybin=$(pipx_python "$py") || { fail "$name: python $py missing"; continue; }
            pyarg=(--python "$pybin")
        fi
        if run pipx install --quiet "${pyarg[@]}" "$spec" >/dev/null 2>&1; then
            if [ -n "$inject" ]; then
                # shellcheck disable=SC2086
                run pipx inject --quiet "$name" ${inject//,/ } >/dev/null 2>&1 || fail "pipx inject $name: $inject"
            fi
            ok "$name"
        else
            fail "pipx $name ($spec)"
        fi
    done
}

install_uv() {
    local name spec with withargs
    local have; have=$(uv tool list 2>/dev/null | awk '/^[^-]/ {print $1}')
    for entry in "${UV_TOOLS[@]}"; do
        IFS='|' read -r name spec with <<< "$entry"
        if grep -qx "$name" <<< "$have"; then
            if [ "$UPGRADE" -eq 1 ]; then run uv tool upgrade "$name" >/dev/null 2>&1 && ok "$name upgraded" || fail "uv upgrade $name"
            else skip "$name"; fi
            continue
        fi
        withargs=()
        for w in ${with//,/ }; do withargs+=(--with "$w"); done
        if [[ $spec == git+* ]]; then spec="$name @ $spec"; fi
        run uv tool install --quiet "${withargs[@]}" "$spec" >/dev/null 2>&1 && ok "$name" || fail "uv $name"
    done
}

install_go() {
    local mod bin
    for mod in "${GO_TOOLS[@]}"; do
        bin=$(basename "$mod"); [[ $bin =~ ^v[0-9]+$ ]] && bin=$(basename "$(dirname "$mod")")
        if [ -x ~/go/bin/"$bin" ] && [ "$UPGRADE" -eq 0 ]; then skip "$bin"; continue; fi
        run go install "$mod@latest" >/dev/null 2>&1 && ok "$bin" || fail "go $mod"
    done
}

install_cargo() {
    local crate bin
    for crate in "${CARGO_TOOLS[@]}"; do
        bin=${crate%-cli}
        if [ -x ~/.cargo/bin/"$bin" ] && [ "$UPGRADE" -eq 0 ]; then skip "$crate"; continue; fi
        run ~/.cargo/bin/cargo install --locked --quiet "$crate" >/dev/null 2>&1 && ok "$crate" || fail "cargo $crate"
    done
}

install_npm() {
    local pkg
    [ "$DRY" -eq 1 ] || npm config set prefix ~/.local >/dev/null
    for pkg in "${NPM_TOOLS[@]}"; do
        if [ "$UPGRADE" -eq 0 ] && [ -d ~/.local/lib/node_modules/"$pkg" ]; then skip "$pkg"; continue; fi
        run npm install -g --silent "$pkg" >/dev/null 2>&1 && ok "$pkg" || fail "npm $pkg"
    done
}

# ============================================================== main
# Make this run see the same PATH new shells will.
. "$REPO"/.config/kali-clean/tooling-env.sh

want env   && phase_env
. "$REPO"/.config/kali-clean/tooling-env.sh
want clean && phase_clean
want pipx  && { log "pipx (${#PIPX_TOOLS[@]} tools)"; install_pipx; }
want uv    && { log "uv tools (${#UV_TOOLS[@]})"; install_uv; }
want go    && { log "Go tools (${#GO_TOOLS[@]})"; install_go; }
want cargo && { log "cargo tools (${#CARGO_TOOLS[@]})"; install_cargo; }
want npm   && { log "npm tools (${#NPM_TOOLS[@]})"; install_npm; }

echo
if [ "${#FAILED[@]}" -gt 0 ]; then
    echo "Finished, ${#FAILED[@]} failed:"
    printf '  - %s\n' "${FAILED[@]}"
    echo "Re-run ./tooling.sh to retry only what is missing."
    exit 1
fi
echo "Done. Open a new shell (or: . ~/.config/kali-clean/tooling-env.sh)."

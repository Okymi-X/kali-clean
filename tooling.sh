#!/bin/bash
# Security tooling for Kali, mirroring the Omarchy workstation: pipx, uv, Go,
# cargo and npm tools installed per user ahead of Kali's packaged copies, the
# DFIR/offensive extras, and a Rust/C cross-compilation toolchain for Windows
# and Linux targets.
# Separate from install.sh (desktop). Safe to re-run: installed tools are skipped.
#
#   ./tooling.sh                 env + clean + install everything
#   ./tooling.sh --dry-run       show what would happen, change nothing
#   ./tooling.sh --yes           do not ask before removing Kali packages
#   ./tooling.sh --skip-clean    keep Kali's packaged copies of the tools
#   ./tooling.sh --only pipx     run one phase: env clean pipx uv go cargo npm
#                                extras payloads dev aliases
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
        -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done
PHASES="env clean pipx uv go cargo npm extras payloads dev aliases"
case " $PHASES " in *" ${ONLY:-env} "*) ;; *) echo "--only takes: $PHASES" >&2; exit 2 ;; esac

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
    "awscli|awscli|3.13|"
    "awscli-local|awscli-local|3.13|"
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
    "dnsrecon|dnsrecon|3.13|"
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
    "oletools|oletools|3.13|"
    "paramspider|git+https://github.com/devanshbatham/ParamSpider.git||"
    "penelope-shell-handler|penelope-shell-handler||"
    "pip-audit|pip-audit||"
    "pkinittools-runner|src:https://github.com/dirkjanm/PKINITtools.git||"
    "plumhound|plumhound||"
    "powerview|powerview||"
    "pre2k|git+https://github.com/garrettfoster13/pre2k.git||"
    "prowler|prowler|3.13|"
    "pwncat-cs|pwncat-cs|3.11|setuptools<81"
    "pwntools|pwntools|3.13|"
    "pypykatz|pypykatz||"
    "python-snap7|python-snap7||"
    "pywal16|pywal16||"
    "pywerview|pywerview|3.13|"
    "pywhisker|pywhisker||"
    "regipy|regipy|3.13|click,tabulate"
    "roadrecon|roadrecon||"
    "roadtx|roadtx||"
    "ropgadget|ropgadget||"
    "ropper|ropper|3.13|"
    "sccmhunter|git+https://github.com/garrettfoster13/sccmhunter.git||"
    "semgrep|semgrep||"
    "sherlock-project|sherlock-project||"
    "shodan|shodan||"
    "sigma-cli|sigma-cli||"
    "smbmap|smbmap||"
    "smtp-user-enum|smtp-user-enum||"
    "socialscan|socialscan||"
    "sprayhound|sprayhound|3.13|setuptools<81"
    "sqlmap|sqlmap||"
    "ssh-audit|ssh-audit||"
    "sslyze|sslyze||"
    "stegcracker|stegcracker||"
    "stegoveritas|stegoveritas||"
    "targetedkerberoast-runner|src:https://github.com/ShutdownRepo/targetedKerberoast.git||"
    "trevorspray|trevorspray||"
    "updog|updog||"
    "uploadserver|uploadserver||"
    "uro|uro||"
    "visidata|visidata||"
    "volatility3|volatility3||"
    "wafw00f|wafw00f||"
    "wesng|wesng||"
    "wfuzz|git+https://github.com/xmendez/wfuzz.git@v3.1.1|3.11|setuptools<81"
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
    github.com/ffuf/ffuf/v2
    github.com/dwisiswant0/crlfuzz/cmd/crlfuzz
    github.com/projectdiscovery/dnsx/cmd/dnsx
    github.com/lc/gau/v2/cmd/gau
    github.com/projectdiscovery/httpx/cmd/httpx
    github.com/projectdiscovery/katana/cmd/katana
    github.com/kubecolor/kubecolor
    github.com/Emoe/kxss
    github.com/sigstore/rekor/cmd/rekor-cli
    github.com/projectdiscovery/subfinder/v2/cmd/subfinder
    github.com/tomnomnom/waybackurls
)

CARGO_TOOLS=(cargo-audit kdbx rusthound-ce vecgrep wasm-bindgen-cli cargo-xwin)

NPM_TOOLS=(@vegamo/deepcode-cli agent-browser apk-mitm ccusage npm-audit-html vercel webhook-cli)

# Kali packages for tools that Kali already ships well (DFIR libyal utils,
# C2 frameworks, Burp, recon helpers).
EXTRA_APT=(
    libbde-utils libevtx-utils libevt-utils libfsapfs-utils libfsext-utils libfshfs-utils
    libfsntfs-utils libfvde-utils liblnk-utils libluksde-utils libmodi-utils libmsiecf-utils
    libolecf-utils pff-tools libregf-utils libscca-utils libsmraw-utils libvhdi-utils
    libvmdk-utils bulk-extractor regripper dumpzilla sliver havoc burpsuite pdfid pdf-parser
    rustscan nmap seclists openvpn fping
)

# Release binaries: "name|url|kind" (kind: bin, gz, zip:<file in zip>, tgz:<file>).
# Versions are pinned; bump them here.
RELEASE_BINS=(
    "kerbrute|https://github.com/ropnop/kerbrute/releases/download/v1.0.3/kerbrute_linux_amd64|bin"
    "hayabusa|https://github.com/Yamato-Security/hayabusa/releases/download/v4.5.2/hayabusa-4.5.2-lin-x64-gnu.zip|zip:hayabusa-4.5.2-lin-x64-gnu"
    "velociraptor|https://github.com/Velocidex/velociraptor/releases/download/v0.77.4/velociraptor-v0.77.4-linux-amd64.gz|gz"
    "avml|https://github.com/microsoft/avml/releases/download/v0.21.0/avml|bin"
    "ngrok|https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-amd64.tgz|tgz:ngrok"
)

# Offensive payloads staged under /opt/payloads for transfer to targets (served
# by the `servepl` alias). Authorized HTB/CTF/lab use. Versions are pinned here.
#
# Git repos cloned whole: "dest-under-payloads|url"
PAYLOAD_GIT=(
    "scripts/nishang|https://github.com/samratashok/nishang"
    "scripts/PowerSploit|https://github.com/PowerShellMafia/PowerSploit"
    "scripts/PrivescCheck|https://github.com/itm4n/PrivescCheck"
    "scripts/Powermad|https://github.com/Kevin-Robertson/Powermad"
    "windows/SharpCollection|https://github.com/Flangvik/SharpCollection"
)

# Single files: "dest-under-payloads|url|kind|exec" (kind: raw, gz,
# zipfile:<member>, tarfile:<member>; exec 1 -> chmod 755).
PAYLOAD_DL=(
    "linux/linpeas.sh|https://github.com/peass-ng/PEASS-ng/releases/latest/download/linpeas.sh|raw|1"
    "linux/LinEnum.sh|https://raw.githubusercontent.com/rebootuser/LinEnum/master/LinEnum.sh|raw|1"
    "linux/lse.sh|https://raw.githubusercontent.com/diego-treitos/linux-smart-enumeration/master/lse.sh|raw|1"
    "linux/linux-exploit-suggester.sh|https://raw.githubusercontent.com/The-Z-Labs/linux-exploit-suggester/master/linux-exploit-suggester.sh|raw|1"
    "linux/pspy64|https://github.com/DominicBreuker/pspy/releases/download/v1.2.1/pspy64|raw|1"
    "linux/pspy32|https://github.com/DominicBreuker/pspy/releases/download/v1.2.1/pspy32|raw|1"
    "linux/chisel|https://github.com/jpillora/chisel/releases/download/v1.12.0/chisel_1.12.0_linux_amd64.gz|gz|1"
    "linux/ligolo-agent|https://github.com/nicocha30/ligolo-ng/releases/download/v0.9.3/ligolo-ng_agent_0.9.3_linux_amd64.tar.gz|tarfile:agent|1"
    "linux/ligolo-proxy|https://github.com/nicocha30/ligolo-ng/releases/download/v0.9.3/ligolo-ng_proxy_0.9.3_linux_amd64.tar.gz|tarfile:proxy|1"
    "windows/winPEASx64.exe|https://github.com/peass-ng/PEASS-ng/releases/latest/download/winPEASx64.exe|raw|0"
    "windows/winPEASany.exe|https://github.com/peass-ng/PEASS-ng/releases/latest/download/winPEASany.exe|raw|0"
    "windows/winPEAS.bat|https://github.com/peass-ng/PEASS-ng/releases/latest/download/winPEAS.bat|raw|0"
    "windows/GodPotato-NET4.exe|https://github.com/BeichenDream/GodPotato/releases/download/V1.20/GodPotato-NET4.exe|raw|0"
    "windows/GodPotato-NET35.exe|https://github.com/BeichenDream/GodPotato/releases/download/V1.20/GodPotato-NET35.exe|raw|0"
    "windows/GodPotato-NET2.exe|https://github.com/BeichenDream/GodPotato/releases/download/V1.20/GodPotato-NET2.exe|raw|0"
    "windows/PrintSpoofer64.exe|https://github.com/itm4n/PrintSpoofer/releases/download/v1.0/PrintSpoofer64.exe|raw|0"
    "windows/PrintSpoofer32.exe|https://github.com/itm4n/PrintSpoofer/releases/download/v1.0/PrintSpoofer32.exe|raw|0"
    "windows/SigmaPotato.exe|https://github.com/tylerdotrar/SigmaPotato/releases/download/v1.2.6/SigmaPotato.exe|raw|0"
    "windows/chisel.exe|https://github.com/jpillora/chisel/releases/download/v1.12.0/chisel_1.12.0_windows_amd64.zip|zipfile:chisel.exe|0"
    "windows/ligolo-agent.exe|https://github.com/nicocha30/ligolo-ng/releases/download/v0.9.3/ligolo-ng_agent_0.9.3_windows_amd64.zip|zipfile:agent.exe|0"
)

# Zip archives extracted whole into a directory: "dest-dir-under-payloads|url"
PAYLOAD_ZIP=(
    "windows/RoguePotato|https://github.com/antonioCoco/RoguePotato/releases/download/1.0/RoguePotato.zip"
    "windows/JuicyPotatoNG|https://github.com/antonioCoco/JuicyPotatoNG/releases/download/v1.1/JuicyPotatoNG.zip"
    "windows/RunasCs|https://github.com/antonioCoco/RunasCs/releases/download/v1.5/RunasCs.zip"
)

# Eric Zimmerman's tools (.NET), run through ~/.dotnet.
EZ_TOOLS=(AmcacheParser AppCompatCacheParser bstrings EvtxECmd JLECmd LECmd MFTECmd PECmd
          RBCmd RECmd SBECmd SQLECmd SrumECmd WxTCmd)

# Didier Stevens scripts: "command|script.py"
DS_TOOLS=(
    "oledump|oledump.py" "base64dump|base64dump.py" "emldump|emldump.py" "rtfdump|rtfdump.py"
    "xmldump|xmldump.py" "zipdump|zipdump.py" "msoffcrypto-crack|msoffcrypto-crack.py"
    "ds-1768|1768.py" "ds-cut-bytes|cut-bytes.py" "ds-format-bytes|format-bytes.py"
    "ds-hash|hash.py" "ds-numbers-to-string|numbers-to-string.py" "ds-re-search|re-search.py"
    "ds-sortcanon|sortcanon.py" "ds-translate|translate.py"
)

# Cross-compilation and Windows internals development.
DEV_APT=(
    mingw-w64 binutils-mingw-w64 musl-tools gcc-aarch64-linux-gnu clang lld llvm
    cmake ninja-build nasm gdb gdb-multiarch radare2 ghidra upx-ucl osslsigncode wine wine64
)
RUST_TARGETS=(x86_64-pc-windows-gnu i686-pc-windows-gnu x86_64-pc-windows-msvc
              x86_64-unknown-linux-musl aarch64-unknown-linux-gnu)
RUST_COMPONENTS=(rust-src rustfmt clippy rust-analyzer)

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
    python3-pypykatz python3-lsassy python3-ldapdomaindump python3-pywerview
    python3-masky python3-dploot python3-msldap ffuf subfinder penelope
    dotnet-host dotnet-hostfxr-6.0 dotnet-runtime-6.0 aspnetcore-runtime-6.0 dotnet-sdk-6.0
)

# ============================================================== env
phase_env() {
    log "Build dependencies"
    local deps=(build-essential pkg-config git curl ca-certificates unzip python3-dev python3-venv
                libffi-dev libssl-dev libkrb5-dev libpcap-dev libxml2-dev libxslt1-dev libjpeg-dev
                zlib1g-dev libsqlite3-dev clang libclang-dev pipx golang-go nodejs npm)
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

    log "sudo secure_path (per-user tool dirs resolve under sudo)"
    # Without this, `sudo nxc`/`sudo responder`/`sudo certipy` fail: sudo ignores
    # the caller's PATH and only searches its own secure_path. Extend it with the
    # per-user bin dirs so tools installed there resolve when run as root.
    local sudoers=/etc/sudoers.d/kali-clean-path
    local user_dirs="$HOME/.local/bin:$HOME/go/bin:$HOME/.cargo/bin:$HOME/.dotnet:$HOME/.pdtm/go/bin:$HOME/.npm-global/bin"
    local secure="$user_dirs:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
    if [ "$DRY" -eq 1 ]; then
        echo "    would set secure_path for sudo -> $secure"
    else
        local tmp; tmp=$(mktemp)
        printf '# kali-clean: resolve per-user tool dirs when running tools with sudo.\nDefaults secure_path="%s"\n' "$secure" > "$tmp"
        if sudo visudo -cqf "$tmp"; then
            sudo install -m 0440 -o root -g root "$tmp" "$sudoers" && ok "sudo resolves $user_dirs"
        else
            fail "sudoers syntax check failed; left $sudoers unchanged"
        fi
        rm -f "$tmp"
    fi

    log "Python interpreters pipx needs (via uv)"
    for v in 3.11 3.12 3.13; do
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

    # Simulate each package and keep any whose removal would take other
    # packages with it (Kali tools such as legion or enum4linux depend on them).
    local removable=() kept=() p r extra removes
    for p in "${present[@]}"; do
        extra=""
        for r in $(apt-get -s remove "$p" 2>/dev/null | awk '/^Remv/ {print $2}'); do
            [[ " ${present[*]} " == *" $r "* || $r == kali-linux-* ]] || extra+=" $r"
        done
        if [ -n "$extra" ]; then kept+=("$p"); else removable+=("$p"); fi
    done
    [ "${#kept[@]}" -gt 0 ] && skip "kept (other Kali tools depend on them): ${kept[*]}"
    if [ "${#removable[@]}" -eq 0 ]; then skip "nothing safe to remove"; return; fi
    # Removing them together must still take nothing else.
    extra=""
    removes=$(apt-get -s remove "${removable[@]}" 2>/dev/null | awk '/^Remv/ {print $2}')
    for r in $removes; do
        [[ " ${removable[*]} " == *" $r "* || $r == kali-linux-* ]] || extra+=" $r"
    done
    if [ -n "$extra" ]; then
        fail "clean aborted: removing ${removable[*]} would also remove$extra"
        return
    fi
    present=("${removable[@]}")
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
    local PIPX_LOG; PIPX_LOG=$(mktemp)
    local name spec py inject venv pyarg=() src
    for entry in "${PIPX_TOOLS[@]}"; do
        IFS='|' read -r name spec py inject <<< "$entry"
        venv=~/.local/share/pipx/venvs/$name
        if [ -d "$venv" ]; then
            if [ "$UPGRADE" -eq 1 ]; then run pipx upgrade "$name" >/dev/null && ok "$name upgraded" || fail "pipx upgrade $name"
            else skip "$name"; fi
            # shellcheck disable=SC2086
            [ -n "$inject" ] && { run pipx inject --quiet --force "$name" ${inject//,/ } >/dev/null 2>&1 || fail "pipx inject $name: $inject"; }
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
        # One retry: a git+https spec fails on a transient network error.
        if run pipx install --quiet "${pyarg[@]}" "$spec" >"$PIPX_LOG" 2>&1 \
            || run pipx install --quiet --force "${pyarg[@]}" "$spec" >"$PIPX_LOG" 2>&1; then
            if [ -n "$inject" ]; then
                # shellcheck disable=SC2086
                run pipx inject --quiet "$name" ${inject//,/ } >/dev/null 2>&1 || fail "pipx inject $name: $inject"
            fi
            ok "$name"
        else
            fail "pipx $name ($spec): $(tail -n 1 "$PIPX_LOG")"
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


# ---------------------------------------------------------------- extras
fetch_bin() {  # name url kind
    local name=$1 url=$2 kind=$3 tmp dest=~/.local/bin/$1
    if [ -x "$dest" ] && [ "$UPGRADE" -eq 0 ]; then skip "$name"; return; fi
    [ "$DRY" -eq 1 ] && { echo "    would fetch: $url"; return; }
    tmp=$(mktemp -d)
    if ! curl -fsSL -o "$tmp/dl" "$url"; then fail "download $name"; rm -rf "$tmp"; return; fi
    case $kind in
        bin) install -m 755 "$tmp/dl" "$dest" ;;
        gz)  gunzip -c "$tmp/dl" > "$tmp/out" && install -m 755 "$tmp/out" "$dest" ;;
        zip:*) unzip -qo "$tmp/dl" -d "$tmp/x" && install -m 755 "$tmp/x/${kind#zip:}" "$dest" ;;
        tgz:*) tar xzf "$tmp/dl" -C "$tmp" && install -m 755 "$tmp/${kind#tgz:}" "$dest" ;;
    esac && ok "$name" || fail "install $name"
    rm -rf "$tmp"
}

# A small exec wrapper in ~/.local/bin.
wrapper() {  # name command...
    local dest=~/.local/bin/$1; shift
    [ "$DRY" -eq 1 ] && return
    printf '#!/bin/bash\nexec %s "$@"\n' "$*" > "$dest" && chmod 755 "$dest"
}

# Clone (or update) a git repo into ~/.local/share/forensics-src and give it a venv.
src_venv() {  # name url python packages...
    local name=$1 url=$2 py=$3 dir=~/.local/share/forensics-src/$1; shift 3
    [ "$DRY" -eq 1 ] && { echo "    would clone $url"; return 0; }
    if [ -d "$dir/.git" ]; then
        [ "$UPGRADE" -eq 1 ] && git -C "$dir" pull -q --ff-only
    else
        git clone -q --depth 1 "$url" "$dir" || return 1
    fi
    [ -x "$dir/.venv/bin/python" ] || uv venv -q --python "$py" "$dir/.venv" || return 1
    if [ -f "$dir/requirements.txt" ]; then
        uv pip install -q --python "$dir/.venv/bin/python" -r "$dir/requirements.txt" || return 1
    fi
    [ $# -eq 0 ] || uv pip install -q --python "$dir/.venv/bin/python" "$@"
}

install_dotnet() {
    if [ -x ~/.dotnet/dotnet ]; then skip "dotnet $(~/.dotnet/dotnet --version 2>/dev/null)"; return 0; fi
    [ "$DRY" -eq 1 ] && { echo "    would install .NET 10 SDK into ~/.dotnet"; return 0; }
    curl -fsSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.$$ \
        && bash /tmp/dotnet-install.$$ --channel 10.0 --install-dir ~/.dotnet >/dev/null \
        && ok "dotnet $(~/.dotnet/dotnet --version)" || { fail ".NET SDK"; rm -f /tmp/dotnet-install.$$; return 1; }
    rm -f /tmp/dotnet-install.$$
}

install_extras() {
    log "Kali packages (${#EXTRA_APT[@]})"
    apt_missing "${EXTRA_APT[@]}"

    log "Release binaries"
    local entry name url kind
    for entry in "${RELEASE_BINS[@]}"; do
        IFS='|' read -r name url kind <<< "$entry"
        fetch_bin "$name" "$url" "$kind"
    done

    log "Personal scripts"
    for f in "$REPO"/tooling/bin/*; do
        [ "$DRY" -eq 1 ] || install -m 755 "$f" ~/.local/bin/"$(basename "$f")"
        ok "$(basename "$f")"
    done

    log "Eric Zimmerman tools (${#EZ_TOOLS[@]})"
    if install_dotnet; then
        local t dir dll
        for t in "${EZ_TOOLS[@]}"; do
            dir=~/.local/share/eztools/$t
            if [ -n "$(find "$dir" -iname "$t.dll" 2>/dev/null | head -1)" ] && [ "$UPGRADE" -eq 0 ]; then skip "$t"; continue; fi
            [ "$DRY" -eq 1 ] && { echo "    would fetch $t"; continue; }
            rm -rf "$dir"; mkdir -p "$dir"
            if curl -fsSL -o "$dir/$t.zip" "https://download.ericzimmermanstools.com/net9/$t.zip" \
               && unzip -qo "$dir/$t.zip" -d "$dir" && rm -f "$dir/$t.zip"; then
                dll=$(find "$dir" -iname "$t.dll" | head -1)
                [ -n "$dll" ] || { fail "$t: no $t.dll in archive"; continue; }
                printf '#!/bin/bash\nexport DOTNET_ROLL_FORWARD=Major DOTNET_CLI_TELEMETRY_OPTOUT=1\nexec ~/.dotnet/dotnet "%s" "$@"\n' "$dll" > ~/.local/bin/"$t"
                chmod 755 ~/.local/bin/"$t"; ok "$t"
            else
                fail "download $t"
            fi
        done
    fi

    log "Didier Stevens suite"
    local ds=~/.local/share/forensics-src/DidierStevensSuite cmd script
    if src_venv DidierStevensSuite https://github.com/DidierStevens/DidierStevensSuite.git 3.12 \
            olefile msoffcrypto-tool pyzipper yara-python; then
        for entry in "${DS_TOOLS[@]}"; do
            IFS='|' read -r cmd script <<< "$entry"
            wrapper "$cmd" "$ds/.venv/bin/python" "$ds/$script"
        done
        ok "${#DS_TOOLS[@]} commands"
    else
        fail "DidierStevensSuite"
    fi

    log "ALEAPP / iLEAPP"
    local tool
    for tool in ALEAPP iLEAPP; do
        local d=~/.local/share/forensics-src/$tool lower=${tool,,}
        if src_venv "$tool" "https://github.com/abrignoni/$tool.git" 3.12; then
            wrapper "$lower" "$d/.venv/bin/python" "$d/$lower.py"; ok "$lower"
        else
            fail "$tool"
        fi
    done
}

# ---------------------------------------------------------------- payloads
install_payloads() {
    local root=/opt/payloads entry dest url kind ex dir name tmp member
    # /opt needs root to create; own it by the user so updates need no sudo.
    if [ ! -d "$root" ]; then
        run sudo install -d -o "$USER" -g "$USER" -m 755 "$root" || { fail "mkdir $root"; return 1; }
    fi
    [ -O "$root" ] || run sudo chown "$USER:$USER" "$root"
    # Migrate a previous ~/payloads into /opt the first time.
    if [ "$DRY" -eq 0 ] && [ -d ~/payloads ] && [ -n "$(ls -A ~/payloads 2>/dev/null)" ]; then
        log "Migrating ~/payloads -> $root"
        cp -an ~/payloads/. "$root"/ && rm -rf ~/payloads && ok "moved existing payloads"
    fi
    mkdir -p "$root"/{linux,windows,scripts}

    log "Payload script repos (${#PAYLOAD_GIT[@]})"
    for entry in "${PAYLOAD_GIT[@]}"; do
        IFS='|' read -r dest url <<< "$entry"
        dir=$root/$dest; name=${dest##*/}
        if [ -d "$dir/.git" ]; then
            [ "$UPGRADE" -eq 1 ] && { run git -C "$dir" pull -q --ff-only && ok "$name (updated)" || fail "git pull $name"; } || skip "$name"
        else
            run git clone -q --depth 1 "$url" "$dir" && ok "$name" || fail "clone $name"
        fi
    done

    log "Payload files (${#PAYLOAD_DL[@]})"
    for entry in "${PAYLOAD_DL[@]}"; do
        IFS='|' read -r dest url kind ex <<< "$entry"
        dest=$root/$dest
        if [ -s "$dest" ] && [ "$UPGRADE" -eq 0 ]; then skip "${dest#$root/}"; continue; fi
        [ "$DRY" -eq 1 ] && { echo "    would fetch: ${dest#$root/}"; continue; }
        tmp=$(mktemp -d)
        if ! curl -fsSL -o "$tmp/dl" "$url"; then fail "download ${dest#$root/}"; rm -rf "$tmp"; continue; fi
        case $kind in
            raw) install -m "$([ "$ex" = 1 ] && echo 755 || echo 644)" "$tmp/dl" "$dest" ;;
            gz)  gunzip -c "$tmp/dl" > "$tmp/out" && install -m 755 "$tmp/out" "$dest" ;;
            zipfile:*) member=${kind#zipfile:}; unzip -qo "$tmp/dl" -d "$tmp/x" \
                && install -m "$([ "$ex" = 1 ] && echo 755 || echo 644)" "$(find "$tmp/x" -name "$member" | head -1)" "$dest" ;;
            tarfile:*) member=${kind#tarfile:}; tar xzf "$tmp/dl" -C "$tmp" \
                && install -m 755 "$(find "$tmp" -name "$member" -type f | head -1)" "$dest" ;;
        esac && ok "${dest#$root/}" || fail "install ${dest#$root/}"
        rm -rf "$tmp"
    done

    log "Payload archives (${#PAYLOAD_ZIP[@]})"
    for entry in "${PAYLOAD_ZIP[@]}"; do
        IFS='|' read -r dest url <<< "$entry"
        dir=$root/$dest; name=${dest##*/}
        if [ -d "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ] && [ "$UPGRADE" -eq 0 ]; then skip "$name"; continue; fi
        [ "$DRY" -eq 1 ] && { echo "    would fetch: $name"; continue; }
        tmp=$(mktemp -d)
        if curl -fsSL -o "$tmp/a.zip" "$url" && mkdir -p "$dir" && unzip -qo "$tmp/a.zip" -d "$dir"; then
            ok "$name"
        else
            fail "download $name"
        fi
        rm -rf "$tmp"
    done

    # Attacker-side pivot tools: expose on PATH (the agents stay target-only payloads).
    log "Pivot tools on PATH"
    local link target
    for link in chisel ligolo-proxy; do
        target=$root/linux/$link
        if [ "$DRY" -eq 1 ]; then echo "    would link $link"; continue; fi
        if [ -x "$target" ]; then
            ln -sfn "$target" ~/.local/bin/"$link" && ok "$link -> $target"
        else
            fail "$link missing at $target"
        fi
    done
}

# ---------------------------------------------------------------- dev
apt_missing() {
    local p missing=()
    for p in "$@"; do pkg_installed "$p" || missing+=("$p"); done
    if [ "${#missing[@]}" -eq 0 ]; then skip "all installed"; return; fi
    run "${APT[@]}" install --no-install-recommends "${missing[@]}" && ok "${missing[*]}" && return
    for p in "${missing[@]}"; do
        run "${APT[@]}" install --no-install-recommends "$p" >/dev/null 2>&1 || fail "apt $p"
    done
}

install_dev() {
    log "Cross-compilers and RE tooling (${#DEV_APT[@]})"
    apt_missing "${DEV_APT[@]}"

    log "Rust toolchain, components and targets"
    local rustup=~/.cargo/bin/rustup
    [ -x "$rustup" ] || { fail "rustup missing (run --only env)"; return; }
    run "$rustup" toolchain install stable --profile minimal >/dev/null 2>&1
    run "$rustup" component add "${RUST_COMPONENTS[@]}" >/dev/null 2>&1 && ok "components: ${RUST_COMPONENTS[*]}" || fail "rust components"
    run "$rustup" target add "${RUST_TARGETS[@]}" >/dev/null 2>&1 && ok "targets: ${RUST_TARGETS[*]}" || fail "rust targets"

    log "Cargo linker config"
    local cfg=~/.cargo/config.toml
    if [ "$DRY" -eq 0 ] && ! grep -q 'kali-clean cross' "$cfg" 2>/dev/null; then
        cat "$REPO"/tooling/cargo-config.toml >> "$cfg"
        ok "$cfg"
    else
        skip "$cfg"
    fi

    log ".NET SDK"
    install_dotnet
}

# ---------------------------------------------------------------- aliases
# Kali-style names for impacket and the runner scripts: impacket-getST, getST.
install_aliases() {
    log "impacket and runner command names"
    local venv bin base n=0 shadowed=()
    # True when a command of that name exists outside the per-user tool dirs.
    system_has() { PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin command -v "$1" >/dev/null 2>&1; }
    for venv in impacket krbrelayx-runner pkinittools-runner gmsadumper-runner targetedkerberoast-runner; do
        for bin in ~/.local/share/pipx/venvs/$venv/bin/*.py; do
            [ -e "$bin" ] || continue
            base=$(basename "$bin" .py)
            [ "$base" = activate_this ] && continue
            [ "$DRY" -eq 1 ] && { n=$((n+1)); continue; }
            ln -sfn ~/.local/bin/"$base.py" ~/.local/bin/"impacket-$base"
            if system_has "$base"; then
                # A bare link here would shadow the system command; drop one left by older runs.
                [ -L ~/.local/bin/"$base" ] && [[ $(readlink ~/.local/bin/"$base") == *"/$base.py" ]] \
                    && rm -f ~/.local/bin/"$base" && shadowed+=("$base")
            elif [ ! -e ~/.local/bin/"$base" ]; then
                ln -sfn ~/.local/bin/"$base.py" ~/.local/bin/"$base"
            fi
            n=$((n+1))
        done
    done
    ok "$n scripts available as <name>.py and impacket-<name>; bare <name> unless the system has one"
    rm -f ~/.local/bin/activate_this ~/.local/bin/impacket-activate_this
    [ "${#shadowed[@]}" -gt 0 ] && ok "removed bare links that shadowed system commands: ${shadowed[*]}"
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
want extras && install_extras
want payloads && { log "Payloads under /opt/payloads"; install_payloads; }
want dev   && install_dev
want aliases && install_aliases

echo
if [ "${#FAILED[@]}" -gt 0 ]; then
    echo "Finished, ${#FAILED[@]} failed:"
    printf '  - %s\n' "${FAILED[@]}"
    echo "Re-run ./tooling.sh to retry only what is missing."
    exit 1
fi
echo "Done. Open a new shell (or: . ~/.config/kali-clean/tooling-env.sh)."

#!/bin/sh
# Plain POSIX sh on purpose: this runs via `curl | sh`, and sh is dash on Ubuntu/WSL.
set -eu

# ─────────────────────────────────────────────────────────────────────────────
# Claude Switch installer
# https://github.com/SaschaHeyer/claude-switch
# ─────────────────────────────────────────────────────────────────────────────

REPO="SaschaHeyer/claude-switch"
INSTALL_DIR="$HOME/.local/bin"
BINARY_NAME="claude-switch"
# Override to install from a checkout, e.g. file:///path/to/claude-switch (used by the tests)
BASE_URL="${CLAUDE_SWITCH_BASE_URL:-https://raw.githubusercontent.com/${REPO}/main}"

# Used when Homebrew isn't there (most Linux and WSL setups). Bump version and checksums together.
GUM_VERSION="2.0.2"
GUM_SHA_Linux_x86_64="d842e06d93dbed90af48cb8dd10698db6f22e331fc40346bb37bbc753109edc2"
GUM_SHA_Linux_arm64="8ebf8b54ec1e8c81f2bb58b59ff9b70998186a4d11375f0cf357b80e0ccfa1d5"
GUM_SHA_Darwin_x86_64="5374966c7c7199ea879fcaa525ddc6d447a098d3d35496e430a9a1ef38d30485"
GUM_SHA_Darwin_arm64="4777a69b1170b8db23c95d5889fb32186cfda1a3ac950d339aa17e3513633890"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

info()    { printf "${CYAN}::${RESET} %s\n" "$1"; }
success() { printf "${GREEN}✔${RESET}  %s\n" "$1"; }
warn()    { printf "${YELLOW}!${RESET}  %s\n" "$1"; }
error()   { printf "${RED}✘${RESET}  %s\n" "$1"; exit 1; }

# ── Preflight checks ────────────────────────────────────────────────────────

download() { # url file
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$1" -o "$2"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$2" "$1"
    else
        error "curl or wget is required to install."
    fi
}

sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | cut -d' ' -f1
    else
        shasum -a 256 "$1" | cut -d' ' -f1
    fi
}

# Put the official gum binary next to claude-switch. No sudo, no package manager.
install_gum_binary() {
    local os arch want name tmp
    os="$(uname -s)"
    arch="$(uname -m)"
    [ "$arch" = "aarch64" ] && arch="arm64"
    case "${os}_${arch}" in
        Linux_x86_64)  want="$GUM_SHA_Linux_x86_64" ;;
        Linux_arm64)   want="$GUM_SHA_Linux_arm64" ;;
        Darwin_x86_64) want="$GUM_SHA_Darwin_x86_64" ;;
        Darwin_arm64)  want="$GUM_SHA_Darwin_arm64" ;;
        *) return 1 ;;
    esac
    name="gum_${GUM_VERSION}_${os}_${arch}"
    tmp="$(mktemp -d)"
    if download "https://github.com/charmbracelet/gum/releases/download/v${GUM_VERSION}/${name}.tar.gz" "$tmp/gum.tar.gz" \
        && [ "$(sha256_of "$tmp/gum.tar.gz")" = "$want" ] \
        && tar -xzf "$tmp/gum.tar.gz" -C "$tmp" \
        && cp "$tmp/$name/gum" "$INSTALL_DIR/gum" \
        && chmod +x "$INSTALL_DIR/gum"; then
        rm -rf "$tmp"
        return 0
    fi
    rm -rf "$tmp"
    return 1
}

check_deps() {
    local claude_path
    # ~/.local/bin is on the PATH from the next terminal on, and Claude Code installs there too
    claude_path="$(PATH="$PATH:$INSTALL_DIR"; command -v claude 2>/dev/null || true)"
    if [ -z "$claude_path" ]; then
        warn "Claude Code not found. Install it first:"
        printf "    ${DIM}https://docs.anthropic.com/en/docs/claude-code${RESET}\n"
        echo ""
    elif [ -n "${WSL_DISTRO_NAME:-}" ]; then
        case "$claude_path" in
            /mnt/[a-z]/*)
                warn "This is the Windows version of Claude Code ($claude_path)."
                warn "Profiles need Claude Code installed inside WSL:"
                printf "    ${DIM}https://docs.anthropic.com/en/docs/claude-code${RESET}\n"
                echo ""
                ;;
        esac
    fi

    if ! command -v gum >/dev/null 2>&1 && [ ! -x "$INSTALL_DIR/gum" ]; then
        info "Installing gum (interactive menus)..."
        if command -v brew >/dev/null 2>&1 && brew install gum; then
            success "Installed gum"
        elif install_gum_binary; then
            success "Installed gum to ${INSTALL_DIR}/gum"
        else
            warn "Could not install gum. Install it yourself, claude-switch needs it:"
            printf "    ${DIM}https://github.com/charmbracelet/gum#installation${RESET}\n"
        fi
    fi
}

# Add ~/.local/bin to the PATH of the user's shell, once.
setup_path() {
    case ":$PATH:" in *":${INSTALL_DIR}:"*) return 0 ;; esac
    NEW_TERMINAL=1

    # Use the login shell: the shell running this script says nothing about the user's shell.
    local shell_config
    case "$(basename "${SHELL:-}")" in
        fish)
            info "Add ${INSTALL_DIR} to your fish PATH (persists across sessions):"
            printf "    ${DIM}fish_add_path %s${RESET}\n" "$INSTALL_DIR"
            return 0
            ;;
        bash)
            shell_config="$HOME/.bashrc"
            # Terminals on macOS open login shells, which skip ~/.bashrc
            if [ "$(uname -s)" = "Darwin" ]; then
                shell_config="$HOME/.bash_profile"
                if [ ! -f "$shell_config" ] && [ -f "$HOME/.profile" ]; then shell_config="$HOME/.profile"; fi
            fi
            ;;
        *) shell_config="$HOME/.zshrc" ;;
    esac

    if ! grep -qF '# Added by claude-switch' "$shell_config" 2>/dev/null; then
        printf '\n# Added by claude-switch\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$shell_config"
        success "Added ${INSTALL_DIR} to your PATH in ${shell_config}"
    fi
}

# ── Install ──────────────────────────────────────────────────────────────────

install() {
    echo ""
    printf "${BOLD}Claude Switch${RESET} — installer\n"
    echo ""

    # Create install directory
    mkdir -p "$INSTALL_DIR"

    # Download the script
    info "Downloading claude-switch..."
    download "${BASE_URL}/claude-switch" "${INSTALL_DIR}/${BINARY_NAME}"

    chmod +x "${INSTALL_DIR}/${BINARY_NAME}"
    success "Installed to ${INSTALL_DIR}/${BINARY_NAME}"

    NEW_TERMINAL=0
    setup_path

    # Install dependencies
    check_deps

    echo ""
    success "Installation complete!"
    echo ""
    if [ "$NEW_TERMINAL" = 1 ]; then
        info "Open a new terminal first, so it finds claude-switch."
        echo ""
    fi
    printf "  Get started:\n"
    printf "    ${CYAN}claude-switch create work${RESET}       ${DIM}# create a profile${RESET}\n"
    printf "    ${CYAN}claude-switch work${RESET}              ${DIM}# launch it${RESET}\n"
    printf "    ${CYAN}claude-switch${RESET}                   ${DIM}# interactive menu${RESET}\n"
    echo ""
}

# ── Uninstall ────────────────────────────────────────────────────────────────

uninstall() {
    echo ""
    printf "${BOLD}Claude Switch${RESET} — uninstaller\n"
    echo ""

    if [ -f "${INSTALL_DIR}/${BINARY_NAME}" ]; then
        rm -f "${INSTALL_DIR}/${BINARY_NAME}"
        success "Removed ${INSTALL_DIR}/${BINARY_NAME}"
    else
        warn "claude-switch not found at ${INSTALL_DIR}/${BINARY_NAME}"
    fi

    echo ""
    info "Profile directories (~/.claude-*) and shell shortcuts were not removed."
    info "Run 'claude-switch delete <name>' first, or remove them manually:"
    printf "    ${DIM}~/.claude-*  ·  aliases in ~/.zshrc or ~/.bashrc  ·  ~/.config/fish/functions/claude-*.fish${RESET}\n"
    echo ""
}

# ── Entry point ──────────────────────────────────────────────────────────────

case "${1:-}" in
    uninstall|--uninstall) uninstall ;;
    *)                     install ;;
esac

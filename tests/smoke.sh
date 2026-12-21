#!/usr/bin/env bash
# End-to-end check in a throwaway HOME: install, create, launch, shortcut, sync, delete.
#   tests/smoke.sh              with a stand-in for Claude Code
#   REAL_CLAUDE=1 tests/smoke.sh   with the installed Claude Code (never logs in)
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
real_claude="$(command -v claude || true)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" SHELL=/bin/bash CLAUDE_SWITCH_BASE_URL="file://$repo"
unset CLAUDE_CONFIG_DIR XDG_CONFIG_HOME 2>/dev/null || true
mkdir -p "$HOME/.claude/projects/p1" "$HOME/.claude/skills" "$tmp/bin"
echo '{}' > "$HOME/.claude/settings.json"
echo 'session' > "$HOME/.claude/projects/p1/a b.jsonl"
cd "$HOME"

ok()   { printf 'ok    %s\n' "$1"; }
fail() { printf 'FAIL  %s\n' "$1"; exit 1; }
check() { local what="$1"; shift; if "$@"; then ok "$what"; else fail "$what"; fi; }

if [ -n "${REAL_CLAUDE:-}" ]; then
    ln -s "$(readlink -f "$real_claude")" "$tmp/bin/claude"
else
    printf '#!/bin/sh\necho "dir=${CLAUDE_CONFIG_DIR:-default}"\n' > "$tmp/bin/claude"
    chmod +x "$tmp/bin/claude"
fi
export PATH="$tmp/bin:$PATH"

# The exact way the README installs it: piped into sh
sh < "$repo/install.sh"
rc="$HOME/.bashrc"
[ "$(uname -s)" = "Darwin" ] && rc="$HOME/.bash_profile"
check "installer adds ~/.local/bin to the PATH" grep -qF '.local/bin' "$rc"

# What a new terminal sees
new_terminal() { bash -c 'shopt -s expand_aliases; . "$1"; eval "$2"' _ "$rc" "$1"; }
check "a new terminal finds claude-switch" new_terminal 'command -v claude-switch >/dev/null'
check "a new terminal finds gum"           new_terminal 'gum --version'
export PATH="$HOME/.local/bin:$PATH"

claude-switch create work
claude-switch create personal
check "shared items are linked" [ -L "$HOME/.claude-work/settings.json" ]

if [ -n "${REAL_CLAUDE:-}" ]; then
    # A made-up login in one profile must not show up in the others
    cat > "$HOME/.claude-work/.credentials.json" <<'J'
{"claudeAiOauth":{"accessToken":"sk-ant-oat01-fake","refreshToken":"sk-ant-ort01-fake","expiresAt":4102444800000,"scopes":["user:inference","user:profile"],"subscriptionType":"pro"}}
J
    claude --version
    logged_in() { claude-switch "$1" auth status 2>&1 | grep -q '"loggedIn": true'; }
    check "work is logged in"         logged_in work
    if logged_in personal; then fail "personal must not see work's login"; fi
    if logged_in default;  then fail "default must not see work's login"; fi
    ok "logins stay separate"
    claude-switch list
else
    check "claude-switch work uses its own folder" [ "$(claude-switch work)" = "dir=$HOME/.claude-work" ]
    check "claude-personal shortcut works in bash" [ "$(new_terminal claude-personal)" = "dir=$HOME/.claude-personal" ]
fi

# Sync: with whatever is installed, and again without rsync
sync_check() {
    local label="$1"
    out="$(claude-switch sync --dry-run)"; echo "$out"
    check "$label: dry run copies nothing" [ ! -e "$HOME/.claude-work/projects/p1/a b.jsonl" ]
    out="$(claude-switch sync)"; echo "$out"
    check "$label: session reaches work"     cmp -s "$HOME/.claude/projects/p1/a b.jsonl" "$HOME/.claude-work/projects/p1/a b.jsonl"
    check "$label: session reaches personal" [ -f "$HOME/.claude-personal/projects/p1/a b.jsonl" ]
    check "$label: reports 2 files"          grep -q 'complete. 2 file' <<< "$out"
    sleep 1.1; echo newer >> "$HOME/.claude-work/projects/p1/a b.jsonl"
    claude-switch sync >/dev/null
    check "$label: newest version wins"      grep -q newer "$HOME/.claude/projects/p1/a b.jsonl"
    check "$label: nothing left to copy"     grep -q 'complete. 0 file' <<< "$(claude-switch sync)"
    rm -rf "$HOME/.claude-work/projects" "$HOME/.claude-personal/projects"
}
if command -v rsync >/dev/null; then sync_check "sync with rsync"; else echo "skip  rsync isn't installed"; fi
mkdir -p "$tmp/norsync"
for d in /usr/bin /bin; do
    for f in "$d"/*; do
        [ "${f##*/}" = rsync ] || [ -e "$tmp/norsync/${f##*/}" ] || ln -s "$f" "$tmp/norsync/${f##*/}" 2>/dev/null || true
    done
done
( PATH="$tmp/bin:$HOME/.local/bin:$(dirname "$(command -v gum)"):$tmp/norsync"
  hash -r
  if command -v rsync >/dev/null; then echo "skip  rsync is next to gum"; else sync_check "sync without rsync"; fi )

# Delete asks for confirmation, which needs a terminal
printf '#!/bin/sh\n[ "$1" = confirm ] && exit 0\nexec "%s" "$@"\n' "$(command -v gum)" > "$tmp/bin/gum"
chmod +x "$tmp/bin/gum"
PATH="$tmp/bin:$PATH" claude-switch delete work
check "delete removes the folder"   [ ! -d "$HOME/.claude-work" ]
if grep -q 'claude-work' "$rc"; then fail "delete removes the shortcut"; fi
ok "delete removes the shortcut"
check "delete keeps other profiles" grep -q 'claude-personal' "$rc"

echo; echo "All checks passed on: $(uname -srm)"

#!/usr/bin/env bash
# Runs inside WSL as a normal user: what someone on a fresh Ubuntu goes through.
set -euo pipefail
. /etc/os-release
echo "$PRETTY_NAME | $(uname -r) | WSL_DISTRO_NAME=${WSL_DISTRO_NAME:-}"
for tool in brew gum rsync; do command -v "$tool" || echo "$tool: not installed"; done

src=~/claude-switch-src
cp -r "$PWD" "$src"
cd ~
curl -fsSL https://claude.ai/install.sh | bash

# A terminal as Ubuntu opens it, without anything this script has set up
terminal() {
    env -i HOME="$HOME" USER="$USER" SHELL=/bin/bash TERM=xterm-256color \
        WSL_DISTRO_NAME="$WSL_DISTRO_NAME" CLAUDE_SWITCH_BASE_URL="file://$src" \
        PATH="${1}/usr/local/bin:/usr/bin:/bin" bash -ic "$2"
}

fresh_user() {
    terminal "" "sh < $src/install.sh"
    terminal "" 'claude-switch create work && claude-switch list'
    terminal "" 'claude-work --version'
}

# Claude Code installed on Windows ignores CLAUDE_CONFIG_DIR, so it has to be refused
windows_claude() {
    local dir=/mnt/c/Users/Public/claude-switch-test out
    mkdir -p "$dir" "$HOME/w/.local/bin"
    printf '#!/bin/sh\necho windows\n' > "$dir/claude"
    if out="$(HOME="$HOME/w" PATH="$dir:/usr/bin:/bin" bash "$src/claude-switch" list 2>&1)"; then
        echo "$out"; echo "FAIL  Windows Claude Code was accepted"; return 1
    fi
    echo "$out"
    grep -q 'Windows version' <<< "$out"
}

# The checks don't share anything (each has its own HOME), so run them side by side
PATH_WITH_CLAUDE="$HOME/.local/bin:$PATH"
PATH="$PATH_WITH_CLAUDE" bash "$src/tests/smoke.sh"               > /tmp/stand-in.log 2>&1 & a=$!
PATH="$PATH_WITH_CLAUDE" REAL_CLAUDE=1 bash "$src/tests/smoke.sh" > /tmp/real-claude.log 2>&1 & b=$!
fresh_user     > /tmp/fresh-user.log 2>&1 & c=$!
windows_claude > /tmp/windows-claude.log 2>&1 & d=$!

failed=0
for job in "$a stand-in" "$b real-claude" "$c fresh-user" "$d windows-claude"; do
    if wait "${job%% *}"; then result=passed; else result=FAILED; failed=1; fi
    echo "::group::${job#* }: $result"; cat "/tmp/${job#* }.log"; echo "::endgroup::"
    echo "$result  ${job#* }"
done
exit $failed

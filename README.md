<div align="center">

# Claude Switch

**Run your work and personal Claude Code accounts side by side.**

One machine. Multiple logins. Zero friction.

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![macOS](https://img.shields.io/badge/macOS-supported-brightgreen.svg)]()
[![Linux](https://img.shields.io/badge/Linux-supported-brightgreen.svg)]()
[![Windows (WSL)](https://img.shields.io/badge/Windows%20(WSL)-supported-brightgreen.svg)]()
[![Claude Code](https://img.shields.io/badge/Claude%20Code-v2.x-blueviolet.svg)](https://docs.anthropic.com/en/docs/claude-code)

<img src="usage.png" alt="Claude Switch interactive menu" width="600">

</div>

---

## New: Claude Switch for Mac

A native Mac app for **Claude Desktop and Claude Code**. Every account opens in its own window with its own login, all at the same time, one click away in the menu bar. Already on Multi-Claude? Your profiles come over in one click, straight from their existing folders.

New in 1.5: live 5-hour and weekly usage for every account, which account has room right now, and Clean up for the worktrees and caches Claude leaves behind. [Watch it in 50 seconds](https://youtu.be/2rhYhxt1MEA).

**$9.99 once, no subscription, at [claudeswitch.dev](https://claudeswitch.dev).** The CLI below stays free and open source, and both use the same profiles.

---

> **Using OpenAI Codex too?** The same idea for Codex: [codex-switch](https://github.com/SaschaHeyer/codex-switch) (free CLI) and [Switch for Codex](https://codexswitch.dev) (Mac app).

## The Problem

Claude Code stores one login per machine. If you have a **work account** (Team/Enterprise) and a **personal account** (Pro/Max), you have to `/logout` and `/login` every time you switch. That gets old fast.

## The Fix

```bash
claude-switch work        # launches Claude with your work account
claude-switch personal    # launches Claude with your personal account
```

That's it. Both can run in separate terminals, simultaneously.

---

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/SaschaHeyer/claude-switch/main/install.sh | sh
```

Works on macOS, Linux and Windows with [WSL](https://learn.microsoft.com/windows/wsl/install). The installer also sets up [gum](https://github.com/charmbracelet/gum) for the menus and adds `~/.local/bin` to your PATH if needed.

<details>
<summary><strong>Manual install</strong></summary>

```bash
# Download
curl -fsSL https://raw.githubusercontent.com/SaschaHeyer/claude-switch/main/claude-switch \
  -o ~/.local/bin/claude-switch

# Make executable
chmod +x ~/.local/bin/claude-switch

# Install gum for the menus (Linux: https://github.com/charmbracelet/gum#installation)
brew install gum
```

</details>

<details>
<summary><strong>Uninstall</strong></summary>

```bash
curl -fsSL https://raw.githubusercontent.com/SaschaHeyer/claude-switch/main/install.sh | sh -s -- uninstall
```

</details>

---

## Quick Start

### 1. Create profiles

```bash
claude-switch create work
claude-switch create personal
```

### 2. Launch Claude with a profile

```bash
claude-switch work
```

Claude opens with that profile's account. On first launch, it'll ask you to log in — you only do this once per profile.

`create` also adds a `claude-<name>` shortcut (e.g. `claude-work`) to your shell: an alias in `~/.zshrc` for zsh or `~/.bashrc` for bash, and a function in `~/.config/fish/functions/` for fish. `delete` removes it again.

### 3. Run both side by side

Open two terminals:

```
Terminal 1                    Terminal 2
$ claude-switch work          $ claude-switch personal
```

Each runs with its own OAuth session, history, and usage tracking. Your skills, settings, and CLAUDE.md are shared across all profiles.

---

## Commands

| Command | Description |
|---------|-------------|
| `claude-switch <name>` | Launch Claude with that profile |
| `claude-switch create [name]` | Create a new profile |
| `claude-switch list` | Show all profiles and login status |
| `claude-switch delete [name]` | Delete a profile |
| `claude-switch sync` | Sync project sessions across all profiles |
| `claude-switch` | Interactive menu |
| `claude-switch help` | Show help |

---

## How It Works

Claude Code reads its config from `~/.claude/`. Claude Switch creates separate directories (`~/.claude-work/`, `~/.claude-personal/`) and tells Claude which one to use via `CLAUDE_CONFIG_DIR`.

```
~/.claude/              ← default profile
~/.claude-work/         ← work profile
~/.claude-personal/     ← personal profile
```

**Shared** across profiles (via symlinks):
- `skills/` — your custom skills
- `settings.json` — preferences
- `CLAUDE.md` — global instructions
- `plugins/` — installed plugins

**Isolated** per profile:
- OAuth credentials (macOS Keychain, or `.credentials.json` in the profile folder on Linux and WSL)
- Session history
- Usage tracking
- Project permissions

### Syncing sessions across profiles

Hit your usage limit on one profile? Sync sessions to another and `/resume` right where you left off:

```bash
claude-switch sync           # bidirectional sync, all profiles
claude-switch sync --dry-run # preview what would change
claude-switch sync -v        # show per-file detail
```

`sync` copies `projects/` and `plans/` between all profiles using a "latest wins" strategy — safe to run repeatedly.

---

## FAQ

<details>
<summary><strong>Does this work with Claude Pro, Max, Team, and Enterprise?</strong></summary>

Yes. Any combination of Claude account types works. A common setup is Team/Enterprise for work + Pro/Max for personal projects.

</details>

<details>
<summary><strong>Can I run both profiles at the same time?</strong></summary>

Yes. Each terminal is an independent Claude session with its own login. That's the whole point.

</details>

<details>
<summary><strong>What about my existing Claude setup?</strong></summary>

Untouched. Your current `~/.claude/` directory becomes your "default" profile. Claude Switch never modifies it — it only creates new directories alongside it.

</details>

<details>
<summary><strong>Do I need to re-login every time?</strong></summary>

No. You log in once per profile. The OAuth tokens are stored in the macOS Keychain (on Linux and WSL, in the profile folder) and persist across sessions.

</details>

<details>
<summary><strong>What if I want different skills per profile?</strong></summary>

By default, skills are symlinked (shared). To use separate skills, remove the symlink and copy the skills directory instead:

```bash
rm ~/.claude-work/skills
cp -r ~/.claude/skills ~/.claude-work/skills
```

</details>

<details>
<summary><strong>Does this work on Linux?</strong></summary>

Yes. The only macOS-specific part is Keychain storage for OAuth tokens. On Linux, Claude Code stores credentials in `~/.claude/.credentials.json`, which is already isolated per config directory.

</details>

<details>
<summary><strong>Does this work on Windows?</strong></summary>

Yes, inside [WSL](https://learn.microsoft.com/windows/wsl/install). Open your WSL terminal, install Claude Code there (not only on Windows), then run the install command above. Plain Windows without WSL (PowerShell, cmd) isn't supported.

</details>

<details>
<summary><strong>Which shells are supported?</strong></summary>

`claude-switch` itself works from any shell. The `claude-<name>` shortcuts are set up for **zsh** (an alias in `~/.zshrc`), **bash** (an alias in `~/.bashrc`, on macOS in `~/.bash_profile`) and **fish** (one autoloaded function file per profile in `~/.config/fish/functions/`). You get the fish shortcut when fish is your login shell or `~/.config/fish` exists. If none of them is detected, the zsh alias is used. In fish the shortcut works right away; in zsh and bash, open a new terminal first.

</details>

<details>
<summary><strong>Can I continue a conversation after hitting my usage limit?</strong></summary>

Yes. Run `claude-switch sync` after hitting your limit, then launch a different profile and use `/resume` to pick up where you left off. The sync copies session files bidirectionally so each profile has a complete view of all conversations.

</details>

<details>
<summary><strong>Does this violate Anthropic's Terms of Service?</strong></summary>

No. Claude Switch is a local shell script that manages separate `~/.claude/` config directories. It doesn't touch, extract, or relay any OAuth tokens. It simply sets the `CLAUDE_CONFIG_DIR` environment variable and launches the official `claude` binary. All authentication and API calls are handled directly by Claude Code — nothing leaves your machine through claude-switch.

</details>

---

## Requirements

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) v2.x+
- [gum](https://github.com/charmbracelet/gum) (the installer sets it up if missing)
- macOS, Linux, or Windows with WSL
- bash 3.2+

---

## Contributing

Contributions welcome. Open an issue or PR.

---

## License

MIT

---

<div align="center">

**Claude Switch** is not affiliated with Anthropic.

</div>

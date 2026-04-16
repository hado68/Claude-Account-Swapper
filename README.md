# Claude Account Swapper

Switch between multiple Claude Code accounts on macOS.

Claude Code stores its OAuth credential in the macOS Keychain and caches account info in `~/.claude.json`. This tool swaps both at once, so you can switch between accounts without `claude logout` / `claude login`.

## Why not `CLAUDE_CONFIG_DIR`?

Claude Code officially supports `CLAUDE_CONFIG_DIR` to run multiple accounts side-by-side:

```bash
alias claude-work='CLAUDE_CONFIG_DIR=~/.claude-work claude'
alias claude-personal='CLAUDE_CONFIG_DIR=~/.claude-personal claude'
```

However, this **completely isolates** each account — sessions, history, settings, plugins, and memory are all separated. There is no way to share them.

This tool takes a different approach: it swaps only the credential and account cache while keeping a **single `~/.claude/` directory**. This means all accounts share the same sessions, settings, plugins, and memory.

|  | Claude Account Swapper | `CLAUDE_CONFIG_DIR` |
|---|---|---|
| Sessions / history | Shared | Isolated |
| Settings | Shared | Isolated |
| Plugins | Shared | Isolated |
| Memory | Shared | Isolated |
| Credential | Swapped | Isolated |

## Requirements

- macOS (uses `security` CLI for Keychain access)
- Python 3
- Claude Code CLI

## Install

```bash
git clone git@github.com:hado68/Claude-Account-Swapper.git
cd Claude-Account-Swapper
./install.sh
```

This copies `claude-cred-register` and `claude-cred-switch` to `~/.local/bin/`.

## Usage

### 1. Register profiles

Login to each account and save it as a named profile:

```bash
# Account A
claude login
claude auth status              # verify email
claude-cred-register work

# Account B
claude logout
claude login                    # login as different account
claude auth status              # verify email
claude-cred-register personal
```

### 2. Switch between profiles

```bash
claude-cred-switch personal     # switch by name
claude-cred-switch 2            # switch by number
claude-cred-switch              # interactive picker
claude-cred-switch ls           # list profiles
```

After switching, restart any running Claude Code sessions.

## How it works

Each profile is stored as a single JSON file in `~/.claude-profiles/`:

```
~/.claude-profiles/
  .active              # name of current profile
  work.json            # credential + account cache + metadata
  personal.json
```

On switch:
1. **Save-back** — writes the current Keychain token back to the active profile (keeps refresh-rotated tokens fresh)
2. **Keychain swap** — loads the target profile's credential into macOS Keychain
3. **Cache swap** — replaces `oauthAccount` in `~/.claude.json` with the target profile's cached account info

## Security

- Profile directory: `0700`, profile files: `0600` (owner-only access)
- Profile names validated against `[a-zA-Z0-9_-]` (prevents path traversal)
- Credential is read from Keychain via stdout capture, not argv
- Keychain write uses `security add-generic-password -U` to preserve existing ACL
- **Known limitation**: `security -w VALUE` briefly exposes the credential in `ps` output (~ms window). The macOS `security` CLI has no stdin alternative. Negligible risk on single-user Mac.

## Uninstall

```bash
rm ~/.local/bin/claude-cred-register ~/.local/bin/claude-cred-switch
rm -rf ~/.claude-profiles  # removes all saved profiles
```

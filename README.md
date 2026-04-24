# Claude Account Swapper

Switch between multiple Claude Code accounts on macOS and Linux. One command: `ccs`.

Claude Code stores its OAuth credential in the macOS Keychain (on Mac) or `~/.claude/.credentials.json` (on Linux), and caches account info in `~/.claude.json`. This tool swaps both at once, so you can switch between accounts without `claude logout` / `claude login`.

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

- macOS (uses `security` CLI for Keychain access), **or** Linux (reads/writes `~/.claude/.credentials.json`)
- Python 3
- Claude Code CLI

## Install

```bash
git clone git@github.com:hado68/Claude-Account-Swapper.git
cd Claude-Account-Swapper
./install.sh
```

Installs `ccs` and the shared `_ccs-lib.sh` helper into `~/.local/bin/`. If you installed an earlier version (the three `claude-cred-*` scripts), `install.sh` cleans those up automatically.

## Usage

```
ccs reg <name>        Save current credential as a named profile
ccs swp [name|num]    Switch to a profile (interactive if omitted)
ccs rm  [-y] <n|num>  Delete a saved profile
ccs ls                List saved profiles
ccs help              Show usage
```

### 1. Register profiles

Login to each account and save it as a named profile:

```bash
# Account A
claude login
claude auth status              # verify email
ccs reg work

# Account B
claude logout
claude login                    # login as different account
claude auth status              # verify email
ccs reg personal
```

Profile names may use `[a-zA-Z0-9_-]` and must not collide with a subcommand name (`reg`, `swp`, `rm`, `ls`, `help`).

### 2. Switch between profiles

```bash
ccs swp personal     # switch by name
ccs swp 2            # switch by number
ccs swp              # interactive picker
ccs ls               # list profiles
```

After switching, restart any running Claude Code sessions.

### 3. Remove a profile

```bash
ccs rm personal     # remove by name (prompts for confirmation)
ccs rm 2            # remove by number
ccs rm -y work      # skip confirmation
ccs rm              # interactive picker
```

Removing a profile only deletes the saved profile file. The live credential in your Keychain / `~/.claude/.credentials.json` is untouched — run `claude logout` if you also want to sign out.

## How it works

Each profile is stored as a single JSON file in `~/.claude-profiles/`:

```
~/.claude-profiles/
  .active              # name of current profile
  work.json            # credential + account cache + metadata
  personal.json
```

On switch:
1. **Save-back** — writes the current live credential back to the active profile (keeps refresh-rotated tokens fresh)
2. **Credential swap** — loads the target profile's credential into the platform store:
   - **macOS:** writes to the Keychain via `security add-generic-password`
   - **Linux:** writes `~/.claude/.credentials.json` atomically (tmp file + rename, mode `0600`)
3. **Cache swap** — replaces `oauthAccount` in `~/.claude.json` with the target profile's cached account info

On Linux, if `CLAUDE_CONFIG_DIR` is set, the credential file is read/written under that directory instead of `~/.claude/`, matching Claude Code's own behavior.

## Security

- Profile directory: `0700`, profile files: `0600` (owner-only access)
- Profile names validated against `[a-zA-Z0-9_-]` (prevents path traversal) and rejected if they collide with subcommand names
- **macOS:** credential is read from the Keychain via stdout capture, not argv. Keychain write uses `security add-generic-password -U` to preserve existing ACL.
  - **Known limitation:** `security -w VALUE` briefly exposes the credential in `ps` output (~ms window). The macOS `security` CLI has no stdin alternative. Negligible risk on single-user Mac.
- **Linux:** credential file is written atomically (mktemp + rename) at mode `0600` — same protection model Claude Code itself uses.

## Uninstall

```bash
rm ~/.local/bin/ccs ~/.local/bin/_ccs-lib.sh
rm -rf ~/.claude-profiles  # removes all saved profiles
```

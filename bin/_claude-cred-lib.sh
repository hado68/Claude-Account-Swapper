#!/bin/bash
# Shared helpers for claude-cred-* scripts. Source this file; do not run it.
#
# Provides:
#   Constants   — PROFILE_DIR, ACTIVE_FILE, CLAUDE_JSON, PLATFORM,
#                 KEYCHAIN_SERVICE, LINUX_CRED_FILE
#   Credential  — read_credential, write_credential, delete_credential
#   Registry    — active_profile, profile_email, list_profiles,
#                 name_by_index, has_profiles, require_supported_platform

PROFILE_DIR="${CLAUDE_CRED_PROFILE_DIR:-$HOME/.claude-profiles}"
ACTIVE_FILE="$PROFILE_DIR/.active"
CLAUDE_JSON="$HOME/.claude.json"

# Platform-specific credential storage.
#   macOS: Keychain (service "Claude Code-credentials") via `security` CLI
#   Linux: plaintext JSON at ~/.claude/.credentials.json, mode 0600
# See: https://code.claude.com/docs/en/iam#credential-management
KEYCHAIN_SERVICE="Claude Code-credentials"
LINUX_CRED_FILE="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.credentials.json"

case "$(uname -s)" in
    Darwin) PLATFORM=macos ;;
    Linux)  PLATFORM=linux ;;
    *)      PLATFORM=unsupported ;;
esac

require_supported_platform() {
    if [ "$PLATFORM" = "unsupported" ]; then
        echo "Error: unsupported platform ($(uname -s)). Only macOS and Linux are supported." >&2
        exit 1
    fi
}

# Print the current credential JSON to stdout; empty string if absent.
read_credential() {
    case "$PLATFORM" in
        macos)
            security find-generic-password -s "$KEYCHAIN_SERVICE" -w 2>/dev/null || printf ''
            ;;
        linux)
            if [ -f "$LINUX_CRED_FILE" ]; then
                cat "$LINUX_CRED_FILE"
            else
                printf ''
            fi
            ;;
    esac
}

# Write credential JSON ($1) into the platform's credential store.
write_credential() {
    local cred="$1"
    case "$PLATFORM" in
        macos)
            # NOTE: -w exposes the value in `ps` output for ~ms. The macOS
            # `security` CLI has no stdin alternative. Acceptable on single-user Mac.
            security add-generic-password \
                -U \
                -s "$KEYCHAIN_SERVICE" \
                -a "$USER" \
                -w "$cred"
            ;;
        linux)
            local dir tmp
            dir="$(dirname "$LINUX_CRED_FILE")"
            if [ ! -d "$dir" ]; then
                mkdir -p "$dir"
                chmod 700 "$dir"
            fi
            umask 077
            tmp=$(mktemp "${LINUX_CRED_FILE}.XXXXXX")
            printf '%s' "$cred" > "$tmp"
            chmod 600 "$tmp"
            mv "$tmp" "$LINUX_CRED_FILE"
            ;;
    esac
}

# Delete the active credential from the platform's store (no error if absent).
delete_credential() {
    case "$PLATFORM" in
        macos)
            security delete-generic-password -s "$KEYCHAIN_SERVICE" >/dev/null 2>&1 || true
            ;;
        linux)
            rm -f "$LINUX_CRED_FILE"
            ;;
    esac
}

# --- Profile registry helpers ---

active_profile() {
    [ -f "$ACTIVE_FILE" ] && cat "$ACTIVE_FILE" 2>/dev/null || printf ''
}

profile_email() {
    python3 -c "
import json, sys
try:    print(json.load(open(sys.argv[1])).get('email',''))
except: print('')
" "$1" 2>/dev/null || printf ''
}

list_profiles() {
    local idx=0 active base email mark
    active=$(active_profile)
    for f in "$PROFILE_DIR"/*.json; do
        [ -f "$f" ] || continue
        idx=$((idx + 1))
        base=$(basename "$f" .json)
        email=$(profile_email "$f")
        mark=" "
        [ "$base" = "$active" ] && mark="*"
        printf "  %s %d) %-20s %s\n" "$mark" "$idx" "$base" "$email"
    done
}

name_by_index() {
    local want="$1" idx=0
    for f in "$PROFILE_DIR"/*.json; do
        [ -f "$f" ] || continue
        idx=$((idx + 1))
        [ "$idx" = "$want" ] && { basename "$f" .json; return 0; }
    done
    return 1
}

has_profiles() {
    [ -d "$PROFILE_DIR" ] && ls "$PROFILE_DIR"/*.json >/dev/null 2>&1
}

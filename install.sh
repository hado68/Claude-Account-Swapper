#!/bin/bash
#
# Install claude-cred-{register,switch,remove} to ~/.local/bin.
#
set -e

INSTALL_DIR="$HOME/.local/bin"
SCRIPT_DIR="$(cd "$(dirname "$0")/bin" && pwd)"

case "$(uname -s)" in
    Darwin|Linux) ;;
    *)
        echo "Error: unsupported platform ($(uname -s)). Only macOS and Linux are supported." >&2
        exit 1
        ;;
esac

mkdir -p "$INSTALL_DIR"

# Shared library (sourced by the command scripts).
cp "$SCRIPT_DIR/_claude-cred-lib.sh" "$INSTALL_DIR/_claude-cred-lib.sh"
chmod 644 "$INSTALL_DIR/_claude-cred-lib.sh"
echo "Installed: $INSTALL_DIR/_claude-cred-lib.sh"

for script in claude-cred-register claude-cred-switch claude-cred-remove; do
    cp "$SCRIPT_DIR/$script" "$INSTALL_DIR/$script"
    chmod +x "$INSTALL_DIR/$script"
    echo "Installed: $INSTALL_DIR/$script"
done

# Check PATH
case ":$PATH:" in
    *":$INSTALL_DIR:"*) ;;
    *)
        echo ""
        echo "WARNING: $INSTALL_DIR is not in PATH."
        echo "Add to your shell profile:"
        echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
        ;;
esac

echo ""
echo "Done. Usage:"
echo "  claude-cred-register <name>   # save current credential"
echo "  claude-cred-switch [name]     # swap credential"
echo "  claude-cred-remove [name]     # delete a saved profile"

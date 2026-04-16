#!/bin/bash
#
# Install claude-cred-register and claude-cred-switch to ~/.local/bin
#
set -e

INSTALL_DIR="$HOME/.local/bin"
SCRIPT_DIR="$(cd "$(dirname "$0")/bin" && pwd)"

mkdir -p "$INSTALL_DIR"

for script in claude-cred-register claude-cred-switch; do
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

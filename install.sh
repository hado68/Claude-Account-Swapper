#!/bin/bash
#
# Install the `ccs` command to ~/.local/bin.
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

# Clean up pre-consolidation installs (claude-cred-{register,switch,remove}).
for old in claude-cred-register claude-cred-switch claude-cred-remove _claude-cred-lib.sh; do
    if [ -f "$INSTALL_DIR/$old" ]; then
        rm -f "$INSTALL_DIR/$old"
        echo "Removed old: $INSTALL_DIR/$old"
    fi
done

cp "$SCRIPT_DIR/_ccs-lib.sh" "$INSTALL_DIR/_ccs-lib.sh"
chmod 644 "$INSTALL_DIR/_ccs-lib.sh"
echo "Installed: $INSTALL_DIR/_ccs-lib.sh"

cp "$SCRIPT_DIR/ccs" "$INSTALL_DIR/ccs"
chmod +x "$INSTALL_DIR/ccs"
echo "Installed: $INSTALL_DIR/ccs"

# Check PATH.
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
echo "  ccs reg <name>        # save current credential"
echo "  ccs swp [name|num]    # switch credential"
echo "  ccs rm  [-y] <n|num>  # delete a saved profile"
echo "  ccs ls                # list profiles"

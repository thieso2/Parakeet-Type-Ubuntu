#!/bin/bash
# Launcher for Parakeet Dictation (local Arch/Hyprland source install)
# Mirrors debian/parakeet-dictation.sh but points at the in-repo venv.

INSTALL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENV_DIR="$INSTALL_DIR/.venv"

if [ ! -x "$VENV_DIR/bin/python" ]; then
    echo "Python virtual environment not found at $VENV_DIR"
    echo "Recreate with: python3 -m venv --system-site-packages '$VENV_DIR'"
    exit 1
fi

exec "$VENV_DIR/bin/python" "$INSTALL_DIR/dictation_app.py" "$@"

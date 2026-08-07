#!/bin/bash
# One-key toggle for Parakeet dictation, for use from a compositor keybind.
#
#   running     -> SIGUSR1, which toggles recording on/off
#   not running -> launch it and start recording straight away
#
# The target comes from a PID file rather than `pkill -f dictation_app.py`:
# that pattern also matches editors, shells and any other process whose command
# line happens to mention the file, and SIGUSR1 kills most of them.

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_FILE="${XDG_RUNTIME_DIR:-/tmp}/parakeet-dictation.pid"
LOG="${XDG_STATE_HOME:-$HOME/.local/state}/parakeet-dictation.log"

if [ -r "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    # Confirm the PID is really the app and not a recycled number.
    if [ -n "$PID" ] && [ -r "/proc/$PID/cmdline" ] &&
       tr '\0' ' ' < "/proc/$PID/cmdline" | grep -q "dictation_app\.py"; then
        kill -USR1 "$PID" && exit 0
    fi
fi

mkdir -p "$(dirname "$LOG")"
echo "--- launched by $(basename "$0") at $(date '+%F %T') ---" >> "$LOG"
PARAKEET_AUTOSTART=1 exec "$DIR/parakeet-dictation.sh" >> "$LOG" 2>&1

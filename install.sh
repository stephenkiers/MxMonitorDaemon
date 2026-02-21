#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLIST_NAME="com.user.monitor-switch.plist"
LAUNCH_AGENTS="$HOME/Library/LaunchAgents"
LOG_DIR="$HOME/.local/log"

echo "Creating log directory..."
mkdir -p "$LOG_DIR"

echo "Making monitor-switch.sh executable..."
chmod +x "$SCRIPT_DIR/monitor-switch.sh"

echo "Symlinking plist into LaunchAgents..."
ln -sf "$SCRIPT_DIR/$PLIST_NAME" "$LAUNCH_AGENTS/$PLIST_NAME"

echo "Loading launch agent..."
launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENTS/$PLIST_NAME" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$LAUNCH_AGENTS/$PLIST_NAME"

echo "Done! monitor-switch agent is running."
echo "Check status: launchctl list | grep monitor-switch"

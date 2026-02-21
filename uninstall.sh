#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLIST_NAME="com.user.monitor-switch.plist"
LAUNCH_AGENTS="$HOME/Library/LaunchAgents"
CONFIG_DIR="$HOME/.config/monitor-switch"

echo "Unloading launch agent..."
launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENTS/$PLIST_NAME" 2>/dev/null || true

echo "Removing plist symlink..."
rm -f "$LAUNCH_AGENTS/$PLIST_NAME"

echo "Removing generated plist..."
rm -f "$SCRIPT_DIR/$PLIST_NAME"

if [[ -d "$CONFIG_DIR" ]]; then
    read -rp "Remove configuration at $CONFIG_DIR? [y/N]: " remove_config
    if [[ "$remove_config" =~ ^[Yy]$ ]]; then
        rm -rf "$CONFIG_DIR"
        echo "Configuration removed."
    else
        echo "Configuration kept at $CONFIG_DIR"
    fi
fi

echo "Done! monitor-switch agent has been removed."

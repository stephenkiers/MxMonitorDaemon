#!/bin/bash
set -e

PLIST_NAME="com.user.monitor-switch.plist"
LAUNCH_AGENTS="$HOME/Library/LaunchAgents"

echo "Unloading launch agent..."
launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENTS/$PLIST_NAME" 2>/dev/null || true

echo "Removing plist symlink..."
rm -f "$LAUNCH_AGENTS/$PLIST_NAME"

echo "Done! monitor-switch agent has been removed."

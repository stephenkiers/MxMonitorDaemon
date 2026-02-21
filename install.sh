#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLIST_NAME="com.user.monitor-switch.plist"
PLIST_TEMPLATE="$SCRIPT_DIR/$PLIST_NAME.template"
PLIST_GENERATED="$SCRIPT_DIR/$PLIST_NAME"
LAUNCH_AGENTS="$HOME/Library/LaunchAgents"
LOG_DIR="$HOME/.local/log"
CONFIG_FILE="$HOME/.config/monitor-switch/config"

# Run setup wizard if no config exists or --reconfigure flag passed
if [[ "$1" == "--reconfigure" ]] || [[ ! -f "$CONFIG_FILE" ]]; then
    bash "$SCRIPT_DIR/setup.sh"
fi

echo ""
echo "Installing monitor-switch agent..."

# Create log directory
mkdir -p "$LOG_DIR"

# Make scripts executable
chmod +x "$SCRIPT_DIR/monitor-switch.sh"
chmod +x "$SCRIPT_DIR/setup.sh"

# Generate plist from template
sed -e "s|__SCRIPT_DIR__|$SCRIPT_DIR|g" \
    -e "s|__LOG_DIR__|$LOG_DIR|g" \
    "$PLIST_TEMPLATE" > "$PLIST_GENERATED"

# Symlink plist into LaunchAgents
mkdir -p "$LAUNCH_AGENTS"
ln -sf "$PLIST_GENERATED" "$LAUNCH_AGENTS/$PLIST_NAME"

# Load the agent
launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENTS/$PLIST_NAME" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$LAUNCH_AGENTS/$PLIST_NAME"

echo "Done! monitor-switch agent is running."
echo "Check status: launchctl list | grep monitor-switch"

#!/bin/bash
set -e

if [[ "$EUID" -ne 0 ]]; then
    echo "Error: This script must be run with sudo."
    echo "Usage: sudo ./uninstall.sh"
    exit 1
fi

REAL_USER="${SUDO_USER:-$(whoami)}"
REAL_UID="$(id -u "$REAL_USER")"
REAL_HOME=$(eval echo "~$REAL_USER")

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLIST_NAME="com.monitor-switch.plist"
LAUNCH_AGENTS="/Library/LaunchAgents"
CONFIG_DIR="/etc/monitor-switch"
LOG_DIR="/var/log/monitor-switch"

# --- Remove current system-wide install ---

echo "Unloading launch agent..."
launchctl bootout "gui/$REAL_UID/com.monitor-switch" 2>/dev/null || true

echo "Removing plist..."
rm -f "$LAUNCH_AGENTS/$PLIST_NAME"

echo "Removing generated plist..."
rm -f "$SCRIPT_DIR/$PLIST_NAME"

# --- Remove legacy per-user install if present ---

LEGACY_PLIST="$REAL_HOME/Library/LaunchAgents/com.user.monitor-switch.plist"
if [[ -f "$LEGACY_PLIST" ]]; then
    echo "Removing legacy per-user plist..."
    launchctl bootout "gui/$REAL_UID/com.user.monitor-switch" 2>/dev/null || true
    rm -f "$LEGACY_PLIST"
fi
rm -f "$SCRIPT_DIR/com.user.monitor-switch.plist"

# --- Optionally remove config and logs ---

if [[ -d "$CONFIG_DIR" ]]; then
    read -rp "Remove configuration at $CONFIG_DIR? [y/N]: " remove_config
    if [[ "$remove_config" =~ ^[Yy]$ ]]; then
        rm -rf "$CONFIG_DIR"
        echo "Configuration removed."
    else
        echo "Configuration kept at $CONFIG_DIR"
    fi
fi

if [[ -d "$LOG_DIR" ]]; then
    read -rp "Remove logs at $LOG_DIR? [y/N]: " remove_logs
    if [[ "$remove_logs" =~ ^[Yy]$ ]]; then
        rm -rf "$LOG_DIR"
        echo "Logs removed."
    else
        echo "Logs kept at $LOG_DIR"
    fi
fi

echo "Done! monitor-switch agent has been removed."

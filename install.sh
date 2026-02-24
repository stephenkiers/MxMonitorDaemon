#!/bin/bash
# install.sh now delegates to setup.sh which handles the full lifecycle:
# config wizard + daemon installation + start
if [[ "$EUID" -ne 0 ]]; then
    echo "Error: This script must be run with sudo."
    echo "Usage: sudo ./install.sh"
    exit 1
fi
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
exec bash "$SCRIPT_DIR/setup.sh" "$@"

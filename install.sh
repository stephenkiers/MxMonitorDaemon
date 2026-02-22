#!/bin/bash
# install.sh now delegates to setup.sh which handles the full lifecycle:
# config wizard + daemon installation + start
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
exec bash "$SCRIPT_DIR/setup.sh" "$@"

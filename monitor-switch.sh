#!/bin/bash
CONFIG_FILE="$HOME/.config/monitor-switch/config"

if [[ ! -f "$CONFIG_FILE" ]]; then
    logger -t monitor-switch "Config not found at $CONFIG_FILE — run install.sh to set up"
    sleep 60
    exit 1
fi

# shellcheck source=/dev/null
source "$CONFIG_FILE"

for var in KEYBOARD_MAC DDC_TOOL MONITOR_NAME MONITOR_DISPLAY_NUM INPUT_CODE; do
    if [[ -z "${!var}" ]]; then
        logger -t monitor-switch "Missing required config key: $var — run install.sh --reconfigure"
        sleep 60
        exit 1
    fi
done

switch_monitor_ddcctl() {
    # Try the configured display number first
    for d in "$MONITOR_DISPLAY_NUM" 1 2 3 4; do
        if ddcctl -d "$d" 2>&1 | grep -qF "$MONITOR_NAME"; then
            logger -t monitor-switch "Found $MONITOR_NAME at display $d, switching to input $INPUT_CODE"
            ddcctl -d "$d" -i "$INPUT_CODE"
            return 0
        fi
    done
    logger -t monitor-switch "$MONITOR_NAME not found, skipping"
    return 1
}

switch_monitor_m1ddc() {
    logger -t monitor-switch "Switching display $MONITOR_DISPLAY_NUM to input $INPUT_CODE"
    m1ddc display "$MONITOR_DISPLAY_NUM" set input "$INPUT_CODE"
}

switch_monitor() {
    if [[ "$DDC_TOOL" == "m1ddc" ]]; then
        switch_monitor_m1ddc
    else
        switch_monitor_ddcctl
    fi
}

PREV_STATE=0

while true; do
    CONNECTED=$(blueutil --is-connected "$KEYBOARD_MAC" 2>/dev/null)
    if [[ "$CONNECTED" == "1" && "$PREV_STATE" == "0" ]]; then
        switch_monitor
    fi
    PREV_STATE="${CONNECTED:-0}"
    sleep 1
done

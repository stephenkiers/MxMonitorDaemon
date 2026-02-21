#!/bin/bash
KEYBOARD_MAC="CB-A6-8B-05-80-A9"
MONITOR_NAME="Dell U4919DW"
INPUT_CODE=14  # USB-C
PREV_STATE=0

switch_monitor() {
    for d in 1 2 3 4; do
        if ddcctl -d "$d" 2>&1 | grep -q "$MONITOR_NAME"; then
            logger -t monitor-switch "Found $MONITOR_NAME at display $d, switching to input $INPUT_CODE"
            ddcctl -d "$d" -i "$INPUT_CODE"
            return 0
        fi
    done
    logger -t monitor-switch "$MONITOR_NAME not found, skipping"
    return 1
}

while true; do
    CONNECTED=$(blueutil --is-connected "$KEYBOARD_MAC" 2>/dev/null)
    if [[ "$CONNECTED" == "1" && "$PREV_STATE" == "0" ]]; then
        switch_monitor
    fi
    PREV_STATE="${CONNECTED:-0}"
    sleep 1
done

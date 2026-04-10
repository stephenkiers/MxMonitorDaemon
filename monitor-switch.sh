#!/bin/bash
export PATH="/usr/local/bin:/opt/homebrew/bin:$PATH"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

CONFIG_FILE="/etc/monitor-switch/config"

if [[ ! -f "$CONFIG_FILE" ]]; then
    log "Config not found at $CONFIG_FILE — run install.sh to set up"
    sleep 60
    exit 1
fi

# shellcheck source=/dev/null
source "$CONFIG_FILE"

# Migrate legacy config key (MONITOR_DISPLAY_NUM -> MONITOR_DISPLAY_ID)
if [[ -z "$MONITOR_DISPLAY_ID" && -n "$MONITOR_DISPLAY_NUM" ]]; then
    MONITOR_DISPLAY_ID="$MONITOR_DISPLAY_NUM"
fi

for var in KEYBOARD_MAC DDC_TOOL MONITOR_NAME MONITOR_DISPLAY_ID INPUT_CODE; do
    if [[ -z "${!var}" ]]; then
        log "Missing required config key: $var — run install.sh --reconfigure"
        sleep 60
        exit 1
    fi
done

log "Starting monitor-switch daemon"
log "  KEYBOARD_MAC=$KEYBOARD_MAC"
log "  DDC_TOOL=$DDC_TOOL"
log "  MONITOR_NAME=$MONITOR_NAME"
log "  MONITOR_DISPLAY_ID=$MONITOR_DISPLAY_ID"
log "  INPUT_CODE=$INPUT_CODE"
log "  blueutil=$(command -v blueutil || echo 'NOT FOUND')"
log "  $DDC_TOOL=$(command -v "$DDC_TOOL" || echo 'NOT FOUND')"

switch_monitor_ddcctl() {
    # MONITOR_DISPLAY_ID is a number for ddcctl; try configured first, then scan
    for d in "$MONITOR_DISPLAY_ID" 1 2 3 4; do
        if ddcctl -d "$d" 2>&1 | grep -qF "$MONITOR_NAME"; then
            log "Found $MONITOR_NAME at display $d, switching to input $INPUT_CODE"
            ddcctl -d "$d" -i "$INPUT_CODE"
            return 0
        fi
    done
    log "$MONITOR_NAME not found, skipping"
    return 1
}

switch_monitor_m1ddc() {
    log "Switching display $MONITOR_DISPLAY_ID to input $INPUT_CODE"
    m1ddc display "$MONITOR_DISPLAY_ID" set input "$INPUT_CODE"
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
    if [[ "$CONNECTED" != "$PREV_STATE" ]]; then
        log "BT state change: $PREV_STATE -> $CONNECTED (keyboard=$KEYBOARD_MAC)"
    fi
    if [[ "$CONNECTED" == "1" && "$PREV_STATE" == "0" ]]; then
        log "Keyboard connected — switching monitor input"
        switch_monitor
    fi
    PREV_STATE="${CONNECTED:-0}"
    sleep 1
done

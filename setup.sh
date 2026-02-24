#!/bin/bash
set -e

if [[ "$EUID" -ne 0 ]]; then
    echo "Error: This script must be run with sudo."
    echo "Usage: sudo ./setup.sh"
    exit 1
fi

REAL_USER="${SUDO_USER:-$(whoami)}"
REAL_UID="$(id -u "$REAL_USER")"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_DIR="/etc/monitor-switch"
CONFIG_FILE="$CONFIG_DIR/config"
PLIST_NAME="com.monitor-switch.plist"
PLIST_TEMPLATE="$SCRIPT_DIR/$PLIST_NAME.template"
PLIST_GENERATED="$SCRIPT_DIR/$PLIST_NAME"
LAUNCH_AGENTS="/Library/LaunchAgents"
LOG_DIR="/var/log/monitor-switch"

# Legacy per-user paths (for migration)
LEGACY_PLIST_NAME="com.user.monitor-switch.plist"
LEGACY_USER_HOME=$(eval echo "~$REAL_USER")
LEGACY_LAUNCH_AGENTS="$LEGACY_USER_HOME/Library/LaunchAgents"

# --- Helpers ---

run_as_user() {
    sudo -u "$REAL_USER" "$@"
}

prompt_choice() {
    local prompt="$1"
    local max="$2"
    local choice
    while true; do
        read -rp "$prompt [1-$max]: " choice
        if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= max )); then
            echo "$choice"
            return
        fi
        echo "Invalid choice. Enter a number between 1 and $max." >&2
    done
}

stop_daemon() {
    if launchctl print "gui/$REAL_UID/com.monitor-switch" &>/dev/null; then
        echo "Stopping running daemon..."
        launchctl bootout "gui/$REAL_UID/com.monitor-switch" 2>/dev/null || true
        echo "Daemon stopped."
    fi
}

migrate_legacy() {
    # Stop and remove old per-user daemon if present
    if launchctl print "gui/$REAL_UID/com.user.monitor-switch" &>/dev/null; then
        echo "Stopping legacy per-user daemon..."
        launchctl bootout "gui/$REAL_UID/com.user.monitor-switch" 2>/dev/null || true
        echo "Legacy daemon stopped."
    fi

    if [[ -f "$LEGACY_LAUNCH_AGENTS/$LEGACY_PLIST_NAME" ]]; then
        echo "Removing legacy plist from $LEGACY_LAUNCH_AGENTS..."
        rm -f "$LEGACY_LAUNCH_AGENTS/$LEGACY_PLIST_NAME"
    fi

    # Clean up old generated plist in repo dir
    if [[ -f "$SCRIPT_DIR/$LEGACY_PLIST_NAME" ]]; then
        rm -f "$SCRIPT_DIR/$LEGACY_PLIST_NAME"
    fi
}

start_daemon() {
    echo ""
    echo "Installing monitor-switch agent..."

    mkdir -p "$LOG_DIR"
    chmod 1777 "$LOG_DIR"

    chmod +x "$SCRIPT_DIR/monitor-switch.sh"
    chmod +x "$SCRIPT_DIR/setup.sh"

    sed -e "s|__SCRIPT_DIR__|$SCRIPT_DIR|g" \
        "$PLIST_TEMPLATE" > "$PLIST_GENERATED"

    cp "$PLIST_GENERATED" "$LAUNCH_AGENTS/$PLIST_NAME"
    chown root:wheel "$LAUNCH_AGENTS/$PLIST_NAME"
    chmod 644 "$LAUNCH_AGENTS/$PLIST_NAME"

    launchctl bootout "gui/$REAL_UID/com.monitor-switch" 2>/dev/null || true
    launchctl bootstrap "gui/$REAL_UID" "$LAUNCH_AGENTS/$PLIST_NAME"

    echo "Done! monitor-switch agent is running."
    echo "Check status: launchctl list | grep monitor-switch"
}

# --- Step 0: Migrate legacy per-user install ---

migrate_legacy

# --- Step 1: Handle existing installation ---

if [[ -f "$CONFIG_FILE" ]]; then
    echo "Existing configuration found at $CONFIG_FILE:"
    echo "---"
    cat "$CONFIG_FILE"
    echo "---"
    echo ""
    read -rp "Reconfigure? [y/N]: " reconfigure
    if [[ ! "$reconfigure" =~ ^[Yy]$ ]]; then
        echo "Keeping existing configuration."
        exit 0
    fi
    echo ""
    stop_daemon
    rm -f "$CONFIG_FILE"
    echo "Old configuration removed."
    echo ""
fi

# --- Step 2: Detect architecture ---

ARCH="$(uname -m)"
if [[ "$ARCH" == "arm64" ]]; then
    DDC_TOOL="m1ddc"
    echo "Detected Apple Silicon (arm64) — will use m1ddc"
else
    DDC_TOOL="ddcctl"
    echo "Detected Intel ($ARCH) — will use ddcctl"
fi
echo ""

# --- Step 3: Check dependencies ---

MISSING=()

if ! run_as_user bash -c 'command -v brew' &>/dev/null; then
    echo "Error: Homebrew is required but not installed for user $REAL_USER."
    echo "Install it from https://brew.sh"
    exit 1
fi

if ! run_as_user bash -c "command -v blueutil" &>/dev/null; then
    MISSING+=("blueutil")
fi

if ! run_as_user bash -c "command -v $DDC_TOOL" &>/dev/null; then
    MISSING+=("$DDC_TOOL")
fi

if [[ ${#MISSING[@]} -gt 0 ]]; then
    echo "Missing dependencies: ${MISSING[*]}"
    read -rp "Install via Homebrew? [Y/n]: " install_deps
    if [[ "$install_deps" =~ ^[Nn]$ ]]; then
        echo "Cannot continue without dependencies. Exiting."
        exit 1
    fi
    for dep in "${MISSING[@]}"; do
        echo "Installing $dep..."
        run_as_user brew install "$dep"
    done
    echo ""
fi

echo "All dependencies installed."
echo ""

# --- Step 4: Keyboard selection ---

echo "Scanning paired Bluetooth devices..."
echo ""

DEVICES=()
MACS=()
while IFS= read -r line; do
    # blueutil --paired outputs lines like:
    # address: CB-A6-8B-05-80-A9, connected (master, -67 dBm), not favourite, paired, name: "MX Keys", ...
    mac=$(echo "$line" | grep -oE '[0-9A-Fa-f]{2}(-[0-9A-Fa-f]{2}){5}' | head -1)
    name=$(echo "$line" | sed -n 's/.*name: "\([^"]*\)".*/\1/p')
    if [[ -n "$mac" && -n "$name" ]]; then
        DEVICES+=("$name")
        MACS+=("$mac")
    fi
done < <(run_as_user blueutil --paired)

if [[ ${#DEVICES[@]} -eq 0 ]]; then
    echo "No paired Bluetooth devices found."
    echo "Pair your keyboard in System Settings > Bluetooth first."
    exit 1
fi

echo "Paired Bluetooth devices:"
for i in "${!DEVICES[@]}"; do
    printf "  %d) %s (%s)\n" $((i + 1)) "${DEVICES[$i]}" "${MACS[$i]}"
done
echo ""

choice=$(prompt_choice "Select your keyboard" "${#DEVICES[@]}")
KEYBOARD_MAC="${MACS[$((choice - 1))]}"
KEYBOARD_NAME="${DEVICES[$((choice - 1))]}"
echo "Selected: $KEYBOARD_NAME ($KEYBOARD_MAC)"
echo ""

# --- Step 5: Monitor selection ---

echo "Scanning connected monitors..."
echo ""

MONITORS=()
MONITOR_IDS=()

if [[ "$DDC_TOOL" == "m1ddc" ]]; then
    while IFS= read -r line; do
        # m1ddc display list outputs lines like: "[2] LG ULTRAFINE (D8B42437-E107-4872-957B-5EE3C7398CBE)"
        # Extract UUID (stable) instead of display number (shifts on dock reconnect)
        uuid=$(echo "$line" | sed -n 's/.*(\([0-9A-Fa-f-]*\))$/\1/p')
        name=$(echo "$line" | sed -n 's/^\[[0-9]*\] \(.*\) ([0-9A-Fa-f-]*)$/\1/p')
        if [[ -n "$uuid" && -n "$name" && "$name" != "(null)" ]]; then
            MONITORS+=("$name")
            MONITOR_IDS+=("$uuid")
        fi
    done < <(run_as_user m1ddc display list 2>/dev/null || true)
else
    for d in 1 2 3 4; do
        output=$(run_as_user ddcctl -d "$d" 2>&1 || true)
        name=$(echo "$output" | sed -n 's/.*I: got edid\.name: \(.*\)/\1/p' | head -1)
        if [[ -n "$name" ]]; then
            MONITORS+=("$name")
            MONITOR_IDS+=("$d")
        fi
    done
fi

if [[ ${#MONITORS[@]} -eq 0 ]]; then
    echo "No monitors found via $DDC_TOOL."
    echo "Make sure your monitor is connected (dock/cable plugged in) and try again."
    echo "Note: DDC/CI must be enabled in your monitor's OSD settings."
    exit 1
fi

echo "Detected monitors:"
for i in "${!MONITORS[@]}"; do
    printf "  %d) %s\n" $((i + 1)) "${MONITORS[$i]}"
done
echo ""

choice=$(prompt_choice "Select your monitor" "${#MONITORS[@]}")
MONITOR_NAME="${MONITORS[$((choice - 1))]}"
MONITOR_DISPLAY_ID="${MONITOR_IDS[$((choice - 1))]}"
echo "Selected: $MONITOR_NAME"
echo ""

# --- Step 6: Input source selection ---

echo "Common DDC/CI input source codes:"
if [[ "$DDC_TOOL" == "m1ddc" ]]; then
    echo "  1) USB-C   (27) — most common for USB-C on Apple Silicon"
    echo "  2) HDMI-1  (17)"
    echo "  3) HDMI-2  (18)"
    echo "  4) DP-1    (15)"
    echo "  5) DP-2    (16)"
    echo "  6) Custom code"
    CODES=(27 17 18 15 16)
else
    echo "  1) USB-C   (14)"
    echo "  2) HDMI-1  (17)"
    echo "  3) HDMI-2  (18)"
    echo "  4) DP-1    (15)"
    echo "  5) DP-2    (16)"
    echo "  6) Custom code"
    CODES=(14 17 18 15 16)
fi
echo ""

choice=$(prompt_choice "Select the input your Mac is connected to" 6)
if [[ "$choice" -eq 6 ]]; then
    read -rp "Enter custom DDC/CI input code: " INPUT_CODE
else
    INPUT_CODE="${CODES[$((choice - 1))]}"
fi
echo "Selected input code: $INPUT_CODE"
echo ""

# --- Step 7: Confirm & save ---

echo "=== Configuration Summary ==="
echo "  Keyboard:    $KEYBOARD_NAME ($KEYBOARD_MAC)"
echo "  DDC Tool:    $DDC_TOOL"
echo "  Monitor:     $MONITOR_NAME ($MONITOR_DISPLAY_ID)"
echo "  Input Code:  $INPUT_CODE"
echo "  Config File: $CONFIG_FILE"
echo "============================="
echo ""

read -rp "Save this configuration? [Y/n]: " confirm
if [[ "$confirm" =~ ^[Nn]$ ]]; then
    echo "Aborted. No configuration saved."
    exit 1
fi

mkdir -p "$CONFIG_DIR"

# Sanitize values by escaping double quotes
KEYBOARD_MAC_SAFE="${KEYBOARD_MAC//\"/\\\"}"
KEYBOARD_NAME_SAFE="${KEYBOARD_NAME//\"/\\\"}"
MONITOR_NAME_SAFE="${MONITOR_NAME//\"/\\\"}"

cat > "$CONFIG_FILE" <<EOF
KEYBOARD_MAC="$KEYBOARD_MAC_SAFE"
KEYBOARD_NAME="$KEYBOARD_NAME_SAFE"
DDC_TOOL="$DDC_TOOL"
MONITOR_NAME="$MONITOR_NAME_SAFE"
MONITOR_DISPLAY_ID="$MONITOR_DISPLAY_ID"
INPUT_CODE="$INPUT_CODE"
EOF

chmod 644 "$CONFIG_FILE"

echo "Configuration saved to $CONFIG_FILE"

# --- Step 8: Install and start daemon ---

start_daemon

# MxMonitorDaemon

Auto-switch your monitor's input when a Bluetooth keyboard connects — no more reaching for monitor buttons.

Press the Easy-Switch button on your keyboard and the monitor follows automatically.

## How it works

A `launchd` agent polls a Bluetooth keyboard's connection state every second. When the keyboard connects, it uses DDC/CI (`ddcctl` on Intel, `m1ddc` on Apple Silicon) to switch the monitor to the configured input source.

The agent is installed system-wide in `/Library/LaunchAgents/` so it works for all users on the machine with a single `sudo` install.

## Prerequisites

Just [Homebrew](https://brew.sh). The setup wizard installs everything else (`blueutil`, `ddcctl`/`m1ddc`).

## Install

```bash
sudo ./install.sh
```

On first run, an interactive wizard walks you through:

1. Architecture detection (Intel vs Apple Silicon)
2. Installing missing dependencies via Homebrew
3. Selecting your Bluetooth keyboard from paired devices
4. Selecting your monitor from detected displays
5. Choosing the input source (USB-C, HDMI, DisplayPort, etc.)

Configuration is saved to `/etc/monitor-switch/config`.

## Reconfigure

```bash
sudo ./install.sh --reconfigure
```

Re-run the wizard to change keyboard, monitor, or input settings.

## Uninstall

```bash
sudo ./uninstall.sh
```

Stops the agent and optionally removes the config and log directories.

## Verify

```bash
launchctl list | grep monitor-switch
log show --predicate 'eventMessage contains "monitor-switch"' --last 5m
```

## Logs

- `/var/log/monitor-switch/monitor-switch.stdout.log`
- `/var/log/monitor-switch/monitor-switch.stderr.log`

## Config file

The wizard writes a shell-sourceable config at `/etc/monitor-switch/config`:

```bash
KEYBOARD_MAC="CB-A6-8B-05-80-A9"
KEYBOARD_NAME="MX Keys"
DDC_TOOL="ddcctl"
MONITOR_NAME="Dell U4919DW"
MONITOR_DISPLAY_ID="D8B42437-E107-4872-957B-5EE3C7398CBE"
INPUT_CODE="14"
```

Edit this file directly or run `sudo ./install.sh --reconfigure` to re-run the wizard. After editing the config, re-run `sudo ./install.sh` to reload the agent with the new settings.

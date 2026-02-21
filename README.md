# MxMonitorDaemon

Auto-switch your monitor's input when a Bluetooth keyboard connects — no more reaching for monitor buttons.

Press the Easy-Switch button on your keyboard and the monitor follows automatically.

## How it works

A `launchd` agent polls a Bluetooth keyboard's connection state every second. When the keyboard connects, it uses DDC/CI (`ddcctl` on Intel, `m1ddc` on Apple Silicon) to switch the monitor to the configured input source.

## Prerequisites

Just [Homebrew](https://brew.sh). The setup wizard installs everything else (`blueutil`, `ddcctl`/`m1ddc`).

## Install

```bash
./install.sh
```

On first run, an interactive wizard walks you through:

1. Architecture detection (Intel vs Apple Silicon)
2. Installing missing dependencies via Homebrew
3. Selecting your Bluetooth keyboard from paired devices
4. Selecting your monitor from detected displays
5. Choosing the input source (USB-C, HDMI, DisplayPort, etc.)

Configuration is saved to `~/.config/monitor-switch/config`.

## Reconfigure

```bash
./install.sh --reconfigure
```

Re-run the wizard to change keyboard, monitor, or input settings.

## Uninstall

```bash
./uninstall.sh
```

Stops the agent and optionally removes the config directory.

## Verify

```bash
launchctl list | grep monitor-switch
log show --predicate 'eventMessage contains "monitor-switch"' --last 5m
```

## Logs

- `~/.local/log/monitor-switch.stdout.log`
- `~/.local/log/monitor-switch.stderr.log`

## Config file

The wizard writes a shell-sourceable config at `~/.config/monitor-switch/config`:

```bash
KEYBOARD_MAC="CB-A6-8B-05-80-A9"
KEYBOARD_NAME="MX Keys"
DDC_TOOL="ddcctl"
MONITOR_NAME="Dell U4919DW"
MONITOR_DISPLAY_NUM="1"
INPUT_CODE="14"
```

Edit this file directly or run `./install.sh --reconfigure` to re-run the wizard. After editing the config, re-run `./install.sh` to reload the agent with the new settings.

# MxMonitorDaemon

Auto-switch Dell U4919DW monitor input when the MX Keys keyboard connects via Bluetooth.

Press the MX Keys Easy-Switch button and the monitor follows — no more reaching for monitor buttons.

## How it works

A `launchd` agent polls the MX Keys Bluetooth connection state every second. When the keyboard connects, it uses `ddcctl` to find the Dell monitor and switch its input to USB-C.

## Prerequisites

```bash
brew install blueutil ddcctl
```

## Install

```bash
./install.sh
```

## Uninstall

```bash
./uninstall.sh
```

## Verify

```bash
launchctl list | grep monitor-switch
log show --predicate 'eventMessage contains "monitor-switch"' --last 5m
```

## Logs

- `~/.local/log/monitor-switch.stdout.log`
- `~/.local/log/monitor-switch.stderr.log`

## ARM Mac

This setup is for the x86 MacBook Pro (USB-C input, code 14). For the ARM Mac, swap `ddcctl` for `m1ddc` and change the input code to match DisplayPort.

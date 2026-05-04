# Eye Rest

A lightweight Windows tool that **forces periodic screen breaks** to protect your eyes. Every N minutes of active computer use, it blacks out all monitors for M seconds — and you can't skip it.

## Why?

Staring at screens for long periods causes eye strain, dry eyes, and fatigue. The 20-20-20 rule (every 20 minutes, look at something 20 feet away for 20 seconds) is widely recommended by eye care professionals. Eye Rest enforces this habit automatically.

## Features

- **Forced breaks** — Fullscreen black overlay on all monitors, blocks keyboard and Alt+F4, auto-dismisses after countdown
- **Smart timer** — Only counts time when you're actively using the computer. Step away? Timer pauses automatically (via `GetLastInputInfo`)
- **System tray** — Runs in the background with a tray icon showing time remaining. Right-click to trigger a break manually, pause, or exit
- **Zero dependencies** — Pure PowerShell + WinForms, no installation required
- **Multi-monitor** — Blacks out every monitor simultaneously

## Quick Start

1. Download `eye-rest.ps1` and `eye-rest.vbs` to the same folder
2. Double-click `eye-rest.vbs` (or run `install.ps1` to auto-start on login)

That's it. You'll see a tray icon appear. After 20 active minutes, your screens go black for 30 seconds.

## Install (auto-start on login)

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1 -Uninstall
```

## Configuration

Command-line parameters:

| Parameter | Default | Description |
|-----------|---------|-------------|
| `-Interval` | 20 | Active minutes before each break |
| `-Duration` | 30 | Break duration in seconds |
| `-IdleThreshold` | 120 | Seconds of inactivity before pausing the timer |

Example — 25 minutes active, 20-second breaks:

```powershell
powershell -ExecutionPolicy Bypass -File eye-rest.ps1 -Interval 25 -Duration 20
```

To customize the auto-start, edit `eye-rest.vbs` and add the parameters:

```vbs
WshShell.Run "powershell -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & scriptPath & "\eye-rest.ps1"" -Interval 25 -Duration 20", 0, False
```

## How It Works

1. A 1-second timer ticks in the background
2. Each tick checks `GetLastInputInfo` — if you've used the keyboard/m mouse in the last 2 minutes, it counts as "active"
3. Active time accumulates until it reaches the interval (default: 20 min)
4. A fullscreen black WinForms Form covers every monitor, with `TopMost`, hidden cursor, blocked Alt+F4 and keyboard
5. A countdown displays on screen
6. When the countdown reaches 0, the forms close and the timer resets

## Limitations

- **Windows only** — Uses WinForms and Win32 APIs
- **Ctrl+Alt+Del** still works (Windows security requirement, by design)
- **No admin needed** — Key/mouse blocking is done via WinForms events, not `BlockInput`

## Requirements

- Windows 10/11
- PowerShell 5.1+ (built into Windows)
- No additional software needed

## License

[MIT](LICENSE)

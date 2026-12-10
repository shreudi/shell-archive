# `matus` CLI Reference

<!--
Agent Navigation Card:
- Domain: Go CLI & Daemon Control
- Primary Binary: `backend/bin/matus` (or system installed `matus`)
- Socket: `$XDG_RUNTIME_DIR/matus.sock`
- Shell IPC Interface: `qs -p ~/.config/quickshell/matushell/quickshell/shell.qml ipc call <target> <method>`
- Related Docs: .agents/docs/backend/architecture.md, .agents/docs/backend/ipc-protocol.md, .agents/docs/architecture/ipc-and-cli.md
- Relevant Skills: backend-dev
-->

## 1. Overview

`matus` is the command-line entry point for Matushell. It provides:
1. **Daemon Management:** Starting, stopping, supervising, and viewing logs of the Go daemon + Quickshell frontend.
2. **IPC Shell Commands:** Direct programmatic invocation of QML singleton methods via `matus shell <target> <method>`.
3. **Quick System Toggles:** Convenient command-line switches for wallpaper, themes, DND, Game Mode, Keep Awake, and CAVA.

---

## 2. Command Reference

### `matus run`
Starts the daemon socket server and launches Quickshell as a supervised child process.

```bash
matus run [options] [-- qs-args...]
```

| Flag | Long Flag | Description |
| :--- | :--- | :--- |
| `-d` | `--detach`, `--daemonize` | Run daemon and Quickshell in background (detached session). |
| `-v` | `--verbose`, `--debug` | Enable verbose diagnostic logging (`[DBG]`). |
| `-q` | `--quiet` | Quiet mode (log errors only). |
| | `--log-times` | Include microsecond timestamps in log lines. |
| `-s <path>` | `--socket <path>` | Custom Unix domain socket path (default: `$XDG_RUNTIME_DIR/matus.sock`). |
| | `--no-qs` | Start the Go daemon server only without launching Quickshell. |

---

### `matus kill` (alias `matus stop`)
Stops running `matus` daemon and Quickshell child processes gracefully.

```bash
matus kill [options]
matus stop [options]
```

| Flag | Long Flag | Description |
| :--- | :--- | :--- |
| `-f` | `--force` | Send `SIGKILL` if processes do not exit within grace period. |

---

### `matus logs` (alias `matus log`)
Streams or views daemon logs from `~/.cache/matushell/matus.log`.

```bash
matus logs [options]
matus log [options]
```

| Flag | Long Flag | Description |
| :--- | :--- | :--- |
| `-f` | `--follow` | Stream new log lines continuously (`tail -f`). |
| `-n <num>` | `--lines <num>` | Number of recent log lines to display (default: 50). |
| `-o` | `--old` | View logs from previous daemon session (`matus.log.old`). |
| `-c` | `--clear` | Truncate and clear the active log file. |
| `-p` | `--path` | Print absolute file path to the log file. |

---

### `matus shell` (alias `matus ipc`)
Directly invokes Quickshell IPC handlers exported by `quickshell/Modules/Ipc/`.

```bash
matus shell                              # List registered IPC targets
matus shell <target> <method> [args...]  # Invoke an IPC method directly
matus ipc <target> <method> [args...]    # Alias for matus shell
```

#### Supported Targets & Methods:

| Target | Available Methods | Description |
| :--- | :--- | :--- |
| `wallpaper` | `set <path>`, `random`, `current`, `preview <path>`, `stopPreview`, `pause`, `resume`, `togglePause`, `toggle`, `enable`, `disable`, `status` | Control wallpaper rendering and live theme previews |
| `theme` | `mode [dark\|light\|smart]`, `scheme [name]`, `schemes`, `toggle`, `recolor`, `status` | Control Material You dark/light mode and schemes |
| `dnd` | `enable`, `disable`, `toggle`, `status` | Toggle Do Not Disturb mode |
| `gamemode` | `enable`, `disable`, `toggle`, `status` | Toggle Game Mode state |
| `keepawake`| `enable`, `disable`, `toggle`, `status` | Toggle Idle Inhibitor (keep screen awake) |
| `cava` | `enable`, `disable`, `toggle`, `status` | Toggle CAVA background audio visualiser |
| `lock` | `lock`, `status` | Engage the lock screen / report lock state |
| `overview` | `toggle`, `open`, `close` | Toggle, open, or close the workspace overview |
| `screenshot` | `fullscreen`, `region` | Capture fullscreen or region screenshot via AreaPicker |
| `record` | `fullscreen`, `region`, `stop`, `pause`, `status` | Control screen recording via AreaPicker / `gpu-screen-recorder` |

---

### `matus wallpaper` (alias `matus wp`)
Shortcut helper for managing desktop wallpapers and triggering auto-recolor.

```bash
matus wallpaper <command> [args...]
matus wp <command> [args...]
```

```bash
matus wallpaper ~/Pictures/wall.png    # Shortcut: apply wallpaper & recolor
matus wallpaper set /path/to/wall.jpg  # Set wallpaper and update scheme (alias: apply)
matus wallpaper random                 # Apply a random wallpaper (folder + Wallpaper Engine)
matus wallpaper current                # Print active wallpaper path (alias: get)
matus wallpaper preview /path/to/wall  # Live in-memory preview (no disk write)
matus wallpaper stop-preview           # Cancel preview (alias: stoppreview)
matus wallpaper pause                  # Pause live wallpaper playback
matus wallpaper resume                 # Resume live wallpaper playback
matus wallpaper toggle-pause           # Toggle live wallpaper pause state
matus wallpaper toggle                 # Toggle wallpaper visibility
matus wallpaper status                 # Print wallpaper status
```

---

### `matus theme`
Shortcut helper for Material You theming and color palettes.

```bash
matus theme <command> [args...]
```

```bash
matus theme dark                  # Set dark mode
matus theme light                 # Set light mode
matus theme toggle                # Toggle dark / light
matus theme scheme expressive     # Set Matugen scheme to Expressive
matus theme schemes               # List all supported Matugen schemes
matus theme recolor               # Force re-generation of shell palette
matus theme status                # Print active mode and scheme
```

---

### `matus <dnd | gamemode | keepawake | cava>`
Convenience switches for desktop state toggles. Supports boolean aliases (`enable`/`on`/`1`/`true`, `disable`/`off`/`0`/`false`, `status`/`get`).

```bash
matus dnd toggle          # Toggle Do Not Disturb
matus gamemode enable     # Enable Game Mode (or matus gamemode on)
matus keepawake status    # Check Keep Awake status (or matus keepawake get)
matus cava toggle         # Toggle CAVA visualiser
```

---

### `matus overview`
Controls the workspace overview via the `overview` Quickshell IPC target.

```bash
matus overview [toggle|open|close]   # Toggle (default), open, or close workspace overview
```

---

### `matus screenshot`
Captures a fullscreen or region screenshot. Routes to the shell `AreaPicker` via Quickshell IPC when Matushell is active, or falls back to `slurp` + native `wlr_screencopy` (opening `swappy` if installed, or `notify-send`) when inactive.

```bash
matus screenshot              # Capture focused monitor
matus screenshot -r           # Select region (AreaPicker when active, slurp when inactive)
matus screenshot --region     # Long form of -r
```

---

### `matus record`
Controls screen recording via `gpu-screen-recorder`. Routes to the shell `AreaPicker` / `MatusRecorderService` when Matushell is active, or falls back to `slurp` + detached `gpu-screen-recorder` (using `services.recording` from `config.json`) when inactive.

```bash
matus record                  # Toggle fullscreen recording on the focused monitor
matus record -r               # Select a region to record (or stop if already recording)
matus record stop             # Stop active recording
matus record pause            # Toggle pause on active recording
matus record status           # Print current recording status
```

---

### `matus skwd`
Controls and inspects the `skwd-walld` animated wallpaper daemon via the `matus` daemon socket.

```bash
matus skwd status                 # Inspect walld supervision, socket connection, and output status
matus skwd pause                  # Pause animated wallpaper playback on all outputs
matus skwd resume                 # Resume animated wallpaper playback on all outputs
matus skwd apply <path> [-o OUT]  # Apply a wallpaper (still/GIF/video) to an output (default: all outputs)
matus skwd stop                   # Unload skwd-walld entirely (frees renderer VRAM; respawns suppressed)
matus skwd start                  # Respawn skwd-walld after a stop (reconciliation re-applies the wallpaper)
```

---

### `matus clipnotify`
Dedicated internal CLI hook executed by `wl-paste --watch` to process new clipboard entries and trigger toast notifications with lock deduplication.

---

### `matus version`
Prints version numbers for `matus`, `qs` (Quickshell), `hyprctl`, and `matugen`.

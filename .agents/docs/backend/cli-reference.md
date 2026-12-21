# `matus` CLI Reference

<!--
Agent Navigation Card:
- Domain: Go CLI & Daemon Control
- Primary Binary: `backend/bin/matus` (or system installed `matus`)
- Primary Code Locations: `backend/cmd/matus/main.go`, `backend/cmd/matus/doctor.go`, `backend/cmd/matus/setup.go`
- Socket: `$XDG_RUNTIME_DIR/matus.sock`
- Shell IPC Interface: `qs -p ~/.config/quickshell/matushell/quickshell/shell.qml ipc call <target> <method>`
- Related Docs: .agents/docs/backend/architecture.md, .agents/docs/backend/ipc-protocol.md, .agents/docs/architecture/ipc-and-cli.md
- Relevant Skills: backend-dev, deps-sync
-->

## 1. Overview

`matus` is the command-line entry point for Matushell. The root surface is deliberately small — daemon lifecycle plus the two capture utilities that also work when the shell is down. Everything else is a Quickshell IPC target, reached through the single generic passthrough `matus shell <target> <method> [args...]`:

```bash
matus shell dnd toggle
matus shell wallpaper set ~/Pictures/bg.png
matus shell theme set-mode dark
```

Kebab-case method names are converted to the camelCase identifiers the QML handlers register (`stop-preview` → `stopPreview`, `set-mode` → `setMode`). Methods without hyphens pass through unchanged, and new IPC targets/methods need zero CLI changes — there are no per-target wrappers.

Conventions (uniform, enforced via the command table in `backend/cmd/matus/main.go`):
- No args / `-h` / `--help`: short root help to stdout, exit 0. `matus help [command]` and `matus <command> --help` print per-command help.
- Usage errors (unknown command/flag/subcommand): message + `Run 'matus --help' for usage.` (or per-command help hint) on stderr, exit 2. Unknown commands get a `Did you mean ...?` suggestion when close.
- Runtime failures (daemon down, `qs` missing): exit 1.
- Hidden commands (`skwd`, `clipnotify`) work and are helpable but are not listed in root help.

## 2. Daemon

### `matus run [options] [-- qs-args...]`

Start the daemon socket server and supervise Quickshell. Everything after `--` is passed verbatim to Quickshell; unknown flags before `--` are an error.

| Flag | Long Flag | Description |
| :--- | :--- | :--- |
| `-d` | `--detach` | Run daemon and Quickshell in background (detached session). |
| `-v` | `--verbose` | Enable verbose diagnostic logging (`[DBG]`). |
| `-q` | `--quiet` | Quiet mode (log errors only). |
| | `--log-times` | Include microsecond timestamps in log lines. |
| `-s <path>` | `--socket <path>` (or `--socket=<path>`) | Custom Unix socket path (default: `$XDG_RUNTIME_DIR/matus.sock`). |
| | `--no-qs` | Start the Go daemon server only without launching Quickshell. |
| | `--dev` | Launch Quickshell from the local `./quickshell/shell.qml` checkout (or `MATUS_SHELL_DIR`) instead of the installed `-c matus` config. |

### `matus restart [options] [-- qs-args...]`

Stop the running matus unit (daemon, Quickshell, and subprocesses — identical to `matus kill`) and start a fresh detached session (`matus run -d`). If no run options or `-- qs-args` are passed, the previous daemon's flags and Quickshell target (`-p`/`-c`) are preserved. Accepts `-f`/`--force` (passed to the kill step) plus all `matus run` options (`-v`, `-q`, `--log-times`, `-s`/`--socket`, `--no-qs`, and `-- qs-args...`). Aborts without starting a new daemon if the previous unit fails to stop.

### `matus kill [-f|--force]`

Stop the whole matus **unit** as one thing: every `matus run` daemon (found by scanning `/proc` for argv `run`, pidfile as hint only), its descendants (Quickshell, skwd-walld, cava, `wl-paste --watch`), and parentless leftovers from previous instances (`qs` with a matushell target, `skwd-walld`/`skwd-paper`, `wl-paste … clipnotify` — all with PPID 1). Sequence: enumerate the tree first, SIGTERM the daemon(s) (supervisor/service cleanup chain), wait up to 3s for the whole unit to exit, then SIGKILL any survivors (identity re-verified by comm before killing). `-f` skips the grace period and SIGKILLs immediately. Processes leading their own session (the detached `gpu-screen-recorder`) and transient CLI invocations (`matus screenshot`, `matus record`, `matus clipnotify`) are never touched. Pidfile/sockets are removed only once the unit is confirmed gone; exit 1 if anything survives, exit 0 if the unit is stopped or was never running.

### `matus doctor [options]`

Run Arch Linux health diagnostics: checks distro/pacman + AUR helper (`paru`/`yay`), Wayland/Hyprland session environment, `input` group membership, core and optional feature Arch packages (matching `-git`/`-bin` variants in a single `pacman -Q` query), fonts (`Google Sans Flex`, `Material Symbols Rounded`, `Titan One`, Nerd Font, emoji) and icon/cursor themes, `shell.qml` resolution, compiled shaders (`quickshell/Shaders/qsb/*.frag.qsb`), and daemon/socket status. Prints copy-pasteable `pacman` and AUR install commands for any missing packages. Exits `1` if any required check fails, `0` otherwise.

| Flag | Description |
| :--- | :--- |
| `--json` | Output the full diagnostic report as JSON. |
| `--no-color` | Disable ANSI color output (also auto-disabled when `NO_COLOR` is set or stdout is not a TTY). |

> **Keeping checks in sync:** Package, font, shader, and permission checks in `backend/cmd/matus/doctor.go` must stay aligned with `packaging/PKGBUILD` — use the `deps-sync` skill (`.agents/skills/deps-sync/SKILL.md`) whenever adding or changing dependencies or runtime checks.

### `matus setup [options]`

Interactively pick and install optional Matushell dotfiles from `matus-dots` into `$HOME` with automatic timestamped backups. Strictly user-space (no `sudo`).

| Flag | Description |
| :--- | :--- |
| `--all` | Install all default dotfile components non-interactively. |
| `--only <ids>` | Install specific comma-separated component IDs (e.g. `hypr,matugen`). |
| `--with-tapes` | Install all dots using `tapes` (must already be on `$PATH`). |
| `--dry-run` | Preview planned copies and backups without modifying files. |
| `--dots-dir <path>` | Use a specific local `matus-dots` directory. |
| `--offline` | Skip online git sync and use cached/bundled dots only. |

### `matus update [options]`

Upgrade `matus-shell` via `paru`/`yay`, optionally pull and selectively update `matus-dots`, and offer to restart the running `matus` daemon.

| Flag | Description |
| :--- | :--- |
| `--helper <bin>` | AUR helper to use (default: auto-detect `paru` or `yay`). |
| `--skip-pkg` | Skip AUR package upgrade. |
| `--dots` | Update dots without prompting. |
| `--no-dots` | Skip dots update. |
| `--dry-run` | Preview planned package upgrade, dotfile updates, and daemon restart without applying changes. |
| `--dots-dir <path>` | Use a specific local `matus-dots` directory. |

### `matus logs [options]`

View or stream the daemon log at `~/.cache/matushell/matus.log`.

| Flag | Long Flag | Description |
| :--- | :--- | :--- |
| `-f` | `--follow` | Stream new log lines continuously (`tail -f`). |
| `-n <num>` | `--lines` | Number of recent log lines to display (default: 50). |
| `-o` | `--old` | View logs from the previous daemon session (`matus.log.old`). |
| `-c` | `--clear` | Truncate and clear the active log file (and remove `.old`). |
| `-p` | `--path` | Print absolute file path to the log file. |

### `matus version` (`-v`, `--version`)

Print the `matus` version and the versions of its hard dependencies: Quickshell (`qs`), `hyprctl`, `matugen`, and `skwd-walld`.

## 3. Capture (work without the shell)

Both fall back to native Go paths when Quickshell IPC is unreachable — slurp for region selection, `wlr_screencopy` for capture, detached `gpu-screen-recorder` for recording (settings from `config.json`).

### `matus screenshot [-r|--region]`

Capture a screenshot (fullscreen, or region with `-r`). Standalone mode prints the saved path and opens `swappy` if installed (else `notify-send`).

### `matus record [-r|--region|stop|pause|status]`

| Form | Description |
| :--- | :--- |
| *(no args)* | Toggle fullscreen recording on the focused monitor (start if idle, stop if recording). |
| `-r`, `--region` | Select a region to record (or stop if already recording). |
| `stop` | Stop active recording. |
| `pause` | Toggle pause on active recording. |
| `status` | Print current recording status. |

## 4. Shell IPC passthrough

### `matus shell`

Bare `matus shell` lists registered targets/methods (via `qs ipc show`; prints the target table if Quickshell is not running). There is no `matus shell show`/`list` subcommand — bare `matus shell` is the listing form, and `show`/`list` as a target is a usage error. `matus shell <target> <method> [args...]` invokes one method and prints its return string. Targets and methods (typed kebab-case):

| Target | Methods |
| :--- | :--- |
| `wallpaper` | `set <path>`, `apply <path>`, `current`, `random`, `preview <path>`, `stop-preview`, `pause`, `resume`, `toggle-pause`, `toggle`, `enable`, `disable`, `status` |
| `theme` | `get-mode`, `set-mode <dark\|light\|smart>`, `toggle`, `get-scheme-type`, `set-scheme-type <type>`, `get-scheme-types`, `recolor`, `status` |
| `dnd` | `enable`, `disable`, `toggle`, `status` |
| `gamemode` | `enable`, `disable`, `toggle`, `status` |
| `keepawake` | `enable`, `disable`, `toggle`, `status` |
| `cava` | `enable`, `disable`, `toggle`, `status` |
| `lock` | `lock`, `status` |
| `nightlight` | `enable`, `disable`, `toggle`, `set-enabled <bool>`, `status` (status also reports temp/mode; all report `error: night light unavailable` when hyprsunset is absent) |
| `overview` | `toggle`, `open`, `close` |
| `screenshot` | `fullscreen`, `region` |
| `record` | `fullscreen`, `region`, `stop`, `pause`, `status` |

## 5. Hidden commands

### `matus skwd [status|pause|resume|apply|stop|start]`

Control and inspect the skwd-walld wallpaper daemon via the matus daemon socket (not listed in root help; `matus skwd --help` works).

```bash
matus skwd status                 # Inspect walld supervision, socket connection, and output status
matus skwd pause                  # Pause animated wallpaper playback on all outputs
matus skwd resume                 # Resume animated wallpaper playback on all outputs
matus skwd apply <path> [-o OUT]  # Apply a wallpaper (still/GIF/video) to an output (default: all outputs)
matus skwd stop                   # Unload skwd-walld entirely (frees renderer VRAM; respawns suppressed)
matus skwd start                  # Respawn skwd-walld after a stop (reconciliation re-applies the wallpaper)
```

### `matus clipnotify`

Internal hook executed by `wl-paste --watch` to process new clipboard entries and trigger toast notifications with lock deduplication. Not an interactive command.

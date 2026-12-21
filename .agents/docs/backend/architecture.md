# Go Backend Architecture (`matus`)

<!--
Agent Navigation Card:
- Domain: Go Backend Daemon & Supervisor Architecture
- Primary Code Locations: `backend/cmd/matus/`, `backend/internal/`, `quickshell/Services/MatusDaemonService.qml`
- Key Dependencies: `github.com/duxlabs-dev/dux-go`, `skwd-walld`, `skwd-paper`
- Key Symbols: `matus`, `matus.sock`, `Server`, `Service`, `ZwlrScreencopyManagerV1`, `skwd-walld`, `wall.sock`
- Related Docs: .agents/docs/backend/ipc-protocol.md, .agents/docs/backend/cli-reference.md, .agents/docs/architecture/system-services.md, .agents/docs/backend/skwd-integration.md
- Relevant Skills: backend-dev, code-structure
-->

## 1. Overview & Philosophy

`matus` is a lightweight Go daemon and CLI tool that powers the non-UI backend of Matushell. It acts as both the **process supervisor** for Quickshell and the **system services broker** over a dedicated Unix domain socket (`$XDG_RUNTIME_DIR/matus.sock`).

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                                 matus (CLI)                                 │
│                   matus run / restart / kill / doctor / shell / ...         │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │ (Supervises child process)
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                              matus DAEMON (Go)                              │
│                                                                             │
│  ┌─────────────────┐  ┌──────────────────────────────────────────────────┐  │
│  │   Unix Socket   │  │ Subsystems:                                      │  │
│  │     Server      │  │ • metrics (CPU/RAM/Disk/GPU/Net)                 │  │
│  │   (0600 perm)   │◄─┤ • matugen (Material You / Thumbs / Schemes)      │  │
│  │                 │  │ • cava (Audio visualizer streaming)              │  │
│  │                 │  │ • screenshot (Native Wayland screencopy + shm)   │  │
│  │                 │  │ • clipboard (History / decode / notify hook)     │  │
│  │                 │  │ • display (DDC/CI hardware brightness)           │  │
│  │                 │  │ • keyboard (sysfs LEDs for Caps/Num lock)        │  │
│  │                 │  │ • lyrics (6-provider raced LRC parser)           │  │
│  │                 │  │ • nightlight (Hyprland / gammastep temp)         │  │
│  │                 │  │ • power (D-Bus PowerProfiles & sysfs)            │  │
│  │                 │  │ • recorder (gpu-screen-recorder wrapper)         │  │
│  │                 │  │ • weather (Open-Meteo & IP-API cache)            │  │
│  │                 │  │ • skwd (walld delegation: client/supervise/     │  │
│  │                 │  │   reconcile)                                    │  │
│  │                 │  │ • supervisor (Quickshell lifecycle + mimalloc)   │  │
│  └────────┬────────┘  └──────────────────────────────────────────────────┘  │
└───────────┼─────────────────────────────────────────────────────────────────┘
            │
            │ Newline-delimited JSON IPC (`matus.sock`)
            ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                          Quickshell (QML Frontend)                          │
│                                                                             │
│  ┌─────────────────────────┐                                                │
│  │ MatusDaemonService.qml  │ (Quickshell.Io.Socket + SplitParser)           │
│  └────────┬────────────────┘                                                │
│           │ subscribe(type, cb) / subscribeConnected(cb) / messageReceived     │
│           ▼                                                                 │
│  ┌───────────────────────────────────────────────────────────────────────┐  │
│  │ QML Singletons:                                                       │  │
│  │ MatusResourceService, MatusMatugenService, MatusCavaService, etc.     │  │
│  └───────────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Why a Go Backend?

1. **Offloading the Single-Threaded QML Engine:** Heavy compute tasks (parsing huge JSON weather trees, decoding clipboard image thumbnails, querying sysfs or `ddcutil`, polling hardware sensors, and streaming 60FPS CAVA audio byte arrays) run in Go goroutines without blocking Qt Quick's 8ms frame budget.
2. **Native Wayland Protocol Access:** Uses pure Go Wayland client bindings (`dux-go`) for sub-millisecond screencopy and loupe color picking, avoiding subprocess overhead (`grim`/`slurp`/`hyprpicker`).
3. **Survives UI Restarts:** When reloading Quickshell during development or layout tweaks, background state (metrics history, clipboard history, weather caches, CAVA state) remains hot and immediate.

---

## 2. Directory Layout

```
backend/
├── cmd/
│   └── matus/
│       ├── main.go           # Daemon bootstrap, CLI parser (run/restart/kill/logs/shell/...), signal handler, supervisor launch
│       ├── doctor.go         # Arch Linux diagnostics (pacman/AUR deps, fonts, shaders, session, daemon health)
│       └── setup.go          # User-space dotfile setup (`matus setup`) and AUR/dots updater (`matus update`)
├── internal/
│   ├── cava/                 # Cava child process supervisor with FIFO streaming
│   ├── clipboard/            # Clipboard history manager & image thumbnail decoder
│   ├── display/              # DDC/CI monitor brightness controller (ddcutil)
│   ├── dots/                 # matus-dots manifest loader, backup/copy installer, git sync, and Bubble Tea setup/update TUI
│   ├── hyprland/             # Hyprland IPC bridge: native command socket client (eval/reload/getoption)
│   ├── keyboard/             # Linux sysfs / evdev CapsLock & NumLock state monitor
│   ├── logger/               # Thread-safe leveled logger (Debug, Info, Warn, Error)
│   ├── lyrics/               # Six-provider raced lyrics client & LRC/TTML/KRC millisecond timestamp parser
│   ├── matugen/              # Material You palette generator, thumbnail pools, scheme previews
│   ├── metrics/              # Zero-overhead background system metric collector (CPU, RAM, Disk, GPU, Net)
│   ├── nightlight/           # Hyprland / Gammastep / wlsunset color temperature coordinator
│   ├── power/                # D-Bus net.hadess.PowerProfiles client & sysfs governor fallback
│   ├── proto/                # Pure Go Wayland wire protocol bindings (go-wayland-scanner / dux-go)
│   │   ├── generate.go       # go:generate directives
│   │   ├── xml/              # Protocol XML specs (wlr-screencopy-unstable-v1.xml)
│   │   └── wlr_screencopy/   # Generated ZwlrScreencopyManagerV1 bindings
│   ├── recorder/             # gpu-screen-recorder wrapper with live elapsed-time tracking
│   ├── screenshot/           # Native Wayland screencopy, POSIX shm, in-memory crop & loupe color picker
│   ├── server/               # Unix domain socket server, connection management & JSON framing
│   ├── skwd/                 # skwd-walld delegation: NDJSON client, spawn/supervision, boot reconciliation
│   ├── supervisor/           # Quickshell child process supervisor with mimalloc detection
│   └── weather/              # Open-Meteo weather client with geolocation & disk caching
├── Makefile                  # Build targets (build, run, test, fmt, vet, lint, generate)
└── go.mod / go.sum           # Dependencies (dux-go, etc.)
```

---

## 3. Daemon Subsystems

Each package in `backend/internal/` encapsulates a single concern and follows a standard constructor pattern:
```go
type Service struct {
    srv *server.Server
    mu  sync.Mutex
    // subsystem state
}

func New(srv *server.Server) *Service {
    s := &Service{srv: srv}
    s.registerHandlers()
    return s
}
```

### Subsystem Catalog

| Subsystem | Primary Responsibilities | Dependencies / Interfaces |
| :--- | :--- | :--- |
| `server` | Listens on Unix socket, validates framing, dispatches actions, serializes writes per connection | `net.Listener`, `sync.Mutex` per client |
| `supervisor` | Starts Quickshell as child process, injects `mimalloc` (`LD_PRELOAD`) if present, manages restarts | `os/exec`, `mimalloc.so` |
| `metrics` | Samples CPU stats (`/proc/stat`), RAM (`/proc/meminfo`), Disk (`statfs`), GPU (`nvidia-smi` / amdgpu sysfs / DRM fdinfo deltas), Network rates (`/proc/net/dev`) | `/proc`, `sysfs`, `nvidia-smi` |
| `matugen` | Executes Matugen CLI for Material You palettes, hashes scheme states, generates 16-color previews and thumbnail caches | `matugen`, `image/png`, `crypto/sha256` |
| `skwd` | Delegates animated wallpapers to the external `skwd-walld` daemon: NDJSON client with auto-reconnect, spawn/supervision with respawn cooldown, boot reconciliation, and `skwd_apply`/`skwd_set_paused`/`skwd_stop`/`skwd_shutdown`/`skwd_resume`/`skwd_status` IPC actions | `skwd-walld` binary, `wall.sock` NDJSON, `os/exec` |
| `cava` | Reference-counted CAVA lifecycle (`cava_retain` / `cava_release`), parses stdout byte streams into bar height slices | `cava` binary, stdout pipe |
| `clipboard` | Intercepts `wl-paste --watch`, manages deduplicated history entries, decodes base64/image blobs to disk, manages wipe/delete | `wl-paste`, `cliphist` |
| `screenshot` | Direct Wayland frame capturing (`zwlr_screencopy_manager_v1`), POSIX shm allocations (`memfd_create`), in-memory sub-rectangle crop, RGB loupe color picker | `github.com/duxlabs-dev/dux-go`, `memfd` |
| `display` | Queries and adjusts external monitor brightness via DDC/CI buses | `ddcutil` |
| `hyprland` | Bridges daemon IPC to Hyprland's native command socket: fire-and-forget `hypr_eval`/`hypr_reload`, async `hypr_getoption` reply (`hypr_option`); eliminates per-call `hyprctl` process execs from hot paths | Hyprland `.socket.sock`, `server.Go` |
| `keyboard` | Monitors `/sys/class/leds/input*::capslock/brightness` and `numlock` for instant LED toggle broadcasts | Linux `sysfs` |
| `lyrics` | Races six lyric providers with word-sync priority, sidecar lookup, and disk cache; parses `.lrc`/`.ttml`/`.krc` into millisecond timestamp structs | HTTP REST APIs, `dux-go/lyrics` |
| `nightlight` | Queries/sets display color temperature in Kelvin via Hyprland/Gammastep | Hyprland / gammastep |
| `power` | Connects to `net.hadess.PowerProfiles` over system D-Bus (`performance`, `balanced`, `power-saver`), fallback to sysfs CPU governor | D-Bus, `sysfs` |
| `recorder` | Wraps `gpu-screen-recorder` for window/region/fullscreen capture, tracks recording duration and emits state changes; scans `/proc` (1Hz) to adopt externally started sessions so the shell indicator stays truthful | `gpu-screen-recorder` |
| `weather` | Fetches Open-Meteo forecasts (hourly + daily) with IP-API geolocation, enforces 30m disk caching | Open-Meteo API, IP-API |
| `logger` | Provides leveled logging (`[DBG]`, `[INF]`, `[WRN]`, `[ERR]`) with optional microsecond timestamps | `os.Stdout`, `matus.log` |

---

## 4. Native Wayland Integration (`dux-go` & `wlr-screencopy`)

Matushell's screenshot and color picker subsystems implement zero-copy Wayland protocol access derived from the `dux-go` ecosystem (`github.com/duxlabs-dev/dux-go`).

### Protocol Pipeline

1. **Protocol Generation:**
   `backend/internal/proto/` uses `go-wayland-scanner` driven by `make generate` to parse `wlr-screencopy-unstable-v1.xml` and generate Go proxy structs.
2. **Wayland Display Registry:**
   Connects to `$WAYLAND_DISPLAY` via `dux-go/wayland/client.Connect("")`.
   Binds `wl_shm`, `wl_output`, and `zwlr_screencopy_manager_v1`.
3. **Anonymous POSIX Shared Memory (`shm.go`):**
   Allocates shared memory using `memfd_create` (or `shm_open` fallback) with `MFD_CLOEXEC`.
   Memory-maps the buffer with `syscall.Mmap` (`PROT_READ | PROT_WRITE`, `MAP_SHARED`).
   Creates a Wayland buffer via `shm.CreatePool` and `pool.CreateBuffer`.
4. **Frame Capture & In-Memory Crop:**
   Calls `screencopy.CaptureOutput(...)`. The Wayland compositor blits the screen directly into the mapped memory.
   The Go service performs direct row-by-row pixel blitting for region crops (`image.RGBA` / `image.NRGBA`) or samples single pixel coordinates for `pick_color`.
   Encodes the sub-region directly to PNG via standard library `image/png` without touching disk until output write.

**Performance Impact:** Full screencopy + crop + PNG encode completes in **< 15ms** total latency (compared to 150–300ms for external `grim`/`slurp`/`hyprpicker` process cascades).

---

## 5. External Daemon Delegation (`skwd-walld` & `skwd-paper`)

Animated/wallpaper rendering lives OUT of the shell process entirely — since the all-types delegation, walld renders stills, GIFs, AND videos; the QML layer only renders parallax stills, previews, and the failure fallback. The `internal/skwd` subsystem owns the lifecycle of the external `skwd-walld` daemon (AUR `skwd-deck-bin`, which pulls `skwd-paper-bin`) — the same process-boundary pattern as `internal/recorder` (gpu-screen-recorder), but with a persistent supervised child instead of per-capture spawns. Motivation: QtMultimedia inside the QML process cost ~200 MB RSS and hundreds of MiB of VRAM for video wallpapers; walld renders 4K at roughly half the shell's total footprint (see the plan §1 measurements).

### Delegation Chain

```
QML MatusWallpaperService ──matus.sock (skwd_* actions)──▶ internal/skwd ──wall.sock NDJSON──▶ skwd-walld ──supervises──▶ Paper renderer
     (decision + gating)                                      (proxy + supervision)        (wall.* verbs)      (own layer-shell surface)
```

- `internal/skwd/client.go` — NDJSON JSON-RPC client (`{"method","params","id"}` / `{"id","result"|"error"}` / `{"event","data"}`) over `$XDG_RUNTIME_DIR/skwd-wall-v2/wall.sock` (`SKWD_WALL_V2_SOCK` override), auto-reconnect (fixed 2s poll), response/event routing, in-flight failure propagation.
- `internal/skwd/supervise.go` — spawn/supervision with a 30s respawn cooldown, process-group kill (`Setpgid`, SIGTERM → SIGKILL escalation), single-Wait ownership, and `EnsureSkwdConfig` (arms walld's own config: `wallpaperLayer=background`, `notify=false`, `matugen=false`, `restoreOnStartup=false`, `playback.fullscreen=true` + `fullscreenScope="display"`).
- `internal/skwd/reconcile.go` — boot/reconnect reconciliation: re-applies the configured wallpaper (any type; kind derived by `classify.go`) or unloads walld per `~/.config/matushell/config.json` (config stays source of truth).
- `internal/skwd/skwd.go` — IPC surface (`skwd_apply`/`skwd_set_paused`/`skwd_stop`/`skwd_shutdown`/`skwd_resume`/`skwd_status`) and walld-event fan-out to QML broadcasts (`skwd_wall_applied`, `skwd_wall_apply_result`, …).

### Ownership Split (do not duplicate upstream watchers)

walld ships fullscreen/audio playback watchers OFF by default; `EnsureSkwdConfig` arms the fullscreen watcher (`playback.fullscreen=true`, per-`"display"` scope). The shell therefore sends `wall.set_paused` ONLY for its own gating — session lock, screen-off, eco pause — and re-asserts pause on every apply confirmation (shell-owned pause; walld restarts never unpause behind the lock; a no-op for stills). Delegation is type-agnostic and gated purely on parallax: parallax off → walld renders everything (stills apply as `"static"`, animated GIFs probe to `"video"`); parallax on → the QML layer renders stills only, and animated wallpapers degrade to their poster frame.

### Degradation Contract

Missing binary, dead socket, or failed apply never crashes the shell: the QML surface re-maps over the daemon-extracted poster frame (still-frame degrade; `AnimatedWallpaperLayer` is gone — `WallpaperContent` hosts the fallback), walld is fully unloaded unless the applied wallpaper delegates (parallax/disabled states reclaim the renderer's VRAM; boot spawns walld whenever the config delegates, any type), `skwd_apply` respawns on demand (clearing unload suppression), and reconciliation re-applies the wallpaper when walld returns.

### Contract Sources of Truth

- Deep reference & design rationale (package map, ownership matrix, recorded deviations, WE roadmap): `.agents/docs/backend/skwd-integration.md`.
- Wire level: `.agents/docs/backend/ipc-protocol.md` (skwd section) — verbs, aliases, replies, broadcast events.
- Upstream source (opensrc): `~/.opensrc/repos/github.com/liixini/skwd-deck/main` (`crates/wall-proto` wire protocol, `crates/skwd-walld` daemon, `crates/skwd-wall-core` config model, `skwd-helm` CLI for manual testing) and `~/.opensrc/repos/github.com/liixini/skwd-paper/main` (the renderer). License boundary: GPL-3.0-or-later — process-boundary NDJSON IPC only, no code copying into matushell.

---

## 6. Concurrency & Socket Thread Safety

The daemon handles multiple concurrent clients (e.g. Quickshell, CLI invocations, background watch hooks).

### Per-Connection Mutex Model

To guarantee newline-delimited JSON stream integrity and prevent interleaved payload lines:
```go
type clientConn struct {
    conn net.Conn
    mu   sync.Mutex
}
```
- Every client connection is wrapped in a `clientConn` instance.
- `server.Reply(conn, msg)` and `server.Broadcast(msg)` acquire `client.mu.Lock()` with a 5-second write deadline.
- Concurrent broadcasts (e.g. 60 FPS CAVA frames arriving simultaneously with a metrics update) never corrupt or interleave JSON lines.

### Non-Blocking Action Handlers

Inbound socket actions execute inside isolated goroutines spawned per request:
```go
go func() {
    handler(conn, req)
}()
```
Long-running tasks (like `ddcutil` brightness scans or weather HTTP requests) do not block incoming commands or event broadcasts to other clients.

---

## 7. Runtime Paths & State Management

| Path | Purpose | Permissions / Lifecycle |
| :--- | :--- | :--- |
| `$XDG_RUNTIME_DIR/matus.sock` | Unix domain socket for IPC | `0600` (user-only), deleted on shutdown |
| `$XDG_RUNTIME_DIR/skwd-wall-v2/wall.sock` | skwd-walld control socket (`SKWD_WALL_V2_SOCK` overrides) | Owned by walld; client auto-reconnects |
| `~/.config/skwd-wall-v2/config.json` | walld integration config, rewritten by `EnsureSkwdConfig` | User keys outside the managed ones are preserved |
| `~/.cache/matushell/wallposters/` | Animated poster frames + thumbnails (`<hash>_poster.jpg`) | Persistent disk cache |
| `~/.cache/matushell/matus.pid` | Process ID file for daemon discovery | Stored on boot, verified with `signal(0)` |
| `~/.cache/matushell/matus.log` | Active session log output | Append mode; rotated to `matus.log.old` on restart |
| `~/.cache/matushell/weather.json` | Cached Open-Meteo forecast | 30-minute validity threshold |
| `~/.cache/matushell/thumbs/` | Material You wallpaper thumbnail cache | Persistent disk cache |
| `$XDG_RUNTIME_DIR/matushell/snip/` | Ephemeral crop output staging | Created on demand for clipboard transfers |

---

## 8. Developer & Contribution Rules

1. **Subsystem Isolation:** Subsystems must never import or reach into sibling subsystems directly. All inter-service communication routes through `server.Server` actions or broadcast events.
2. **Testing:** Every subsystem must include table-driven unit tests (`*_test.go`). Run `make test` before submitting changes.
3. **Zero Raw Logging:** Always use `matus/internal/logger` (`logger.Debugf`, `logger.Infof`, `logger.Errorf`) instead of standard `fmt.Println` or `log.Printf`.
4. **Clean Code Verification:**
   ```bash
   make fmt     # Format all Go source files
   make vet     # Run Go static analysis
   make lint    # Run golangci-lint
   make test    # Run full test suite
   ```

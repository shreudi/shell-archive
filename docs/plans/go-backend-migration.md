# Matushell Go Backend Migration Architecture & Roadmap
`Keywords: go, daemon, cli, quickshell, ipc, socket, performance, memory, glibc, mimalloc, matugen, metrics, weather, lyrics, display, powerprofiles`

---

## ⚠️ CRITICAL DIRECTIVES FOR AI AGENTS (READ BEFORE IMPLEMENTING)

1. **UNDERSTAND THE CODEBASE FIRST — NEVER BLINDLY FOLLOW THIS PLAN:**
   - Before implementing any phase or modifying any file, read the relevant local QML/JS source files and associated documentation in `docs/architecture/` and `docs/constraints/`.
   - Trace data flows end-to-end (QML UI → Service Singleton → Socket/File → Go Daemon → System/Kernel).
   - This document is a strategic architecture guide, not a rigid script. If you discover a simpler, more idiomatic way that satisfies Ponytail principles and fits Quickshell 0.3+, adopt it.

2. **REFERENCE DANKMATERIALSHELL AS ARCHITECTURAL PROOF-OF-CONCEPT, NOT AS A TEMPLATE TO COPY:**
   - Reference repo: `~/.opensrc/repos/github.com/AvengeMedia/DankMaterialShell/master` (specifically `core/`).
   - DankMaterialShell proves that offloading background work to a Go binary creates an ultra-smooth, low-memory Quickshell experience.
   - **WARNING:** DankMaterialShell is heavily complex (40+ internal packages, gRPC/Protobuf, PAM, Tailscale, EVDEV, full state machines). **DO NOT copy that complexity.** Matushell's Go daemon must remain **minimal, lightweight, and focused strictly on Matushell's needs** as outlined in `docs/plans/gomigrate.md`.

3. **STRICT INTEGRATION RULE:**
   - **Migrate:** File polling, process forks, I2C bus access, HTTP fetching, heavy JSON parsing, worker pools, and process lifecycle supervision.
   - **DO NOT Migrate:** Native Wayland protocols, Pipewire audio, UPower battery, BlueZ Bluetooth, Hyprland window/workspace tracking, desktop entries, or UI layouts. Quickshell already handles these in native C++ with zero overhead.

---

## 1. Problem Statement & Performance Objectives

### 1.1 Root Causes of Quickshell Memory & CPU Creep
1. **glibc Heap Fragmentation:** High-frequency allocations of short-lived strings (CAVA at 60 FPS, `/proc/stat` line splitting every 2s, large JSON responses from weather/matugen) fragment `glibc`'s `ptmalloc` heap arenas. Memory is never returned to the OS, causing Resident Set Size (RSS) to climb from ~460 MB to ~900 MB+ while idling.
2. **Subshell Fork Overhead:** Every QML `Process` invocation executes `fork() + exec()`. Cloning page tables of a 400MB+ process every few seconds causes kernel CPU stalls and TLB thrashing.
3. **QML Thread Frame Drops:** The QML event loop is single-threaded (~8ms frame budget). I2C probes (`ddcutil`), shell pipes (`sensors | grep`), and multi-kilobyte `JSON.parse()` calls on the UI thread cause dropped frames and microstutters during animations.

### 1.2 Target Performance Metrics
* **Quickshell Idle Memory:** **150 MB – 250 MB** (down from 900 MB).
* **Go Daemon Idle Memory:** **15 MB – 25 MB** (managed by Go's aggressive TCMalloc scavenger).
* **Quickshell Background CPU:** **0.0% – 0.2%** at idle.
* **Process Forks per Minute:** **Zero** during steady-state desktop use.

---

## 2. Architecture & Division of Responsibilities

```
                                      ┌───────────────────────────────────────────────────────────┐
                                      │                    matus CLI / DAEMON                     │
                                      │  (Go binary: ~/.config/quickshell/matushell/bin/matus)     │
                                      │                                                           │
                                      │  • Sysfs/Procfs Reader (/proc, /sys, hwmon, DRM, disk)    │
                                      │  • Matugen Worker Pool (parallel dry-runs, palette cache) │
                                      │  • Weather HTTP Engine (Open-Meteo, geocoding, cache)     │
                                      │  • Lyrics HTTP Engine (NetEase, LRCLIB, cache)            │
                                      │  • Display Engine (async I2C/DDC probe, debounced set)    │
                                      │  • PowerProfile Client (native D-Bus org.freedesktop.*)   │
                                      │  • Process Supervisors (hyprsunset, gpu-recorder, Cava)   │
                                      │  • Thumbnail Generator Pool (libvips / native image)      │
                                      └─────────────┬───────────────────────────────▲─────────────┘
                                                    │                               │
                      1. Metrics / Events Stream    │                               │ 2. Command Requests
                         (Unix Socket /tmp/matus.sock)                              │    (Socket JSON-RPC / lines)
                                                    │                               │
                                                    ▼                               │
┌───────────────────────────────────────────────────────────────────────────────────┴─────────────┐
│                                   QUICKSHELL (QML / UI)                                         │
│                                                                                                 │
│  • Pure UI Rendering (Panels, Popouts, Drawers, Hub, OSD, Shaders)                              │
│  • Passive Theme Watching (FileView { path: "colors.json"; watchChanges: true })                │
│  • Native Pipewire Audio (Quickshell.Services.Pipewire + PwObjectTracker)                       │
│  • Native Battery / Power (Quickshell.Services.UPower)                                          │
│  • Native Bluetooth State (Quickshell.Bluetooth)                                                │
│  • Native Wayland Surfaces, Layershell, Input Masks, Exclusives (Quickshell.Wayland)             │
│  • Native Hyprland Workspace & Window IPC (Quickshell.Hyprland)                                 │
│  • Native Desktop Entries & Foreign Toplevels (Quickshell.DesktopEntries, ToplevelManager)      │
│  • Native Notification Server (Quickshell.Services.Notifications)                               │
│  • Native Idle Monitor (Quickshell.Wayland.IdleMonitor)                                         │
│  • Native System Clock (Quickshell.SystemClock)                                                 │
│  • CLI Entrypoint Handlers (Quickshell.Io.IpcHandler)                                           │
└─────────────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Master Service Migration Matrix

| Service | Current Implementation | Migration Plan | Target Backend |
| :--- | :--- | :--- | :--- |
| **`MatusResourceService`** | `/proc/stat` & `/proc/meminfo` via FileView reload; `sensors` + `df` via `sh -c` | Read `/proc/stat`, `/proc/meminfo`, `/sys/class/hwmon/*`, `statfs` natively in Go | **Go Daemon** |
| **`MatusGpuService`** | `nvidia-smi` and generic DRM sysfs / `sensors` forks every 5s | Direct sysfs `/sys/class/drm/*/device/gpu_busy_percent` + Go hwmon temps / NVML | **Go Daemon** |
| **`MatusNetworkUsageService`** | `/proc/net/dev` FileView reload every 1s | Calculate rx/tx delta rates in Go; bundle into consolidated metrics frame | **Go Daemon** |
| **`MatusMatugenService`** | 900 lines of QML dry-run process queues, JSON cache maps, palette dumps | Worker pool in Go for parallel dry-runs; writes atomic `colors.json` & preview stream | **Go Daemon** |
| **`MatusWeatherService`** | `curl` processes for Open-Meteo & IP-API; large JSON parsing in QML | Go `net/http` fetcher, geocoder, disk caching, periodic refresh | **Go Daemon** |
| **`MatusLyricsService`** | `curl` for NetEase/LRCLIB, shell saves to disk, lrc parsing | Go handles HTTP API & cache; QML only synchronizes current timestamp to MPRIS | **Go (Net/Cache) + QML (Sync)** |
| **`MatusDisplayService`** | Boot `ddcutil detect` I2C probe stalls; `brightnessctl`/`ddcutil` forks | Go does async boot probe, channel-debounced DDC writes, sysfs backlight writes | **Go Daemon** |
| **`MatusPowerProfileService`**| Permanent `gdbus monitor` regex stdout scraping + `busctl` spawns | Native binary D-Bus (`godbus`) signal subscription & properties | **Go Daemon** |
| **`MatusNightLightService`** | `hyprsunset` process lifecycle, crash loops, sunset schedule math | Go supervises `hyprsunset` child process and schedule timer | **Go Daemon** |
| **`MatusRecorderService`** | Wraps `record.sh`, polls status via Process, QML elapsed timer | Go manages `gpu-screen-recorder` child lifecycle and tracks elapsed time | **Go Daemon** |
| **`MatusClipboardService`** | Spawns `clipwatch.sh` (`wl-paste --watch`) in QML Process | Go runs clipboard watcher goroutine | **Go Daemon** |
| **`MatusCavaService`** | Spawns `cava`, 60 FPS ASCII parsing in JS, feeds 1D GPU shader | Go supervises `cava`/audio stream, detects silence, streams frames to socket | **Go (Stream) + QML (Shader)** |
| **`MatusWallpaperService`** | Spawns `wallthumb.sh` (ImageMagick) on every image | Go parallel thumbnail worker pool | **Go Daemon (Thumbnails)** |
| **`MatusAudioService`** | `Quickshell.Services.Pipewire` | Keep unchanged (100% native C++ Pipewire API) | **Pure Quickshell** |
| **`MatusBatteryService`** | `Quickshell.Services.UPower` | Keep unchanged (100% native C++ UPower API) | **Pure Quickshell** |
| **`MatusBluetoothService`** | `Quickshell.Bluetooth` | Keep unchanged (native BlueZ D-Bus integration) | **Pure Quickshell** |
| **`MatusIdleService`** | `Quickshell.Wayland.IdleMonitor` | Keep unchanged (native Wayland protocol) | **Pure Quickshell** |
| **`MatusNotificationService`**| `Quickshell.Services.Notifications` | Keep unchanged (native D-Bus notification server) | **Pure Quickshell** |
| **`MatusTaskbarService`** | `ToplevelManager` & `DesktopEntries` | Keep unchanged (native Wayland toplevel protocol) | **Pure Quickshell** |
| **`MatusSystemService`** | `/proc/uptime`, `/etc/os-release` via FileView | Keep unchanged (one-shot static read at boot) | **Pure Quickshell** |
| **`MatusGamemodeService`** | Compositor overrides + in-shell locks | Hybrid: Go triggers compositor eval; QML locks UI widgets & shows OSD | **Hybrid** |

---

## 4. Communication Protocols & Data Contracts

### 4.1 Unix Domain Socket (`/tmp/matus.sock`)
The Go daemon acts as a standard Unix domain socket server (`net.Listen("unix", "/tmp/matus.sock")`). Quickshell connects using its native built-in `Quickshell.Io.Socket` and `Quickshell.Io.SplitParser` (zero C++ plugins or custom compilation required).

#### Socket Lifecycle & Resilience Rules:
* **Daemon Startup Cleanup:** The Go daemon must call `os.Remove("/tmp/matus.sock")` before binding to clear stale socket files from prior crashes.
* **Auto-Reconnect in QML:** When `Socket.connected` flips `false`, QML arms a short retry timer (e.g. 1s) to set `active = true` and seamlessly reconnect when the daemon restarts.
* **Multi-Client Broadcast:** The Go daemon manages a thread-safe list of active connections; metric broadcasts fan out to all connected clients (e.g., Quickshell + CLI inspectors).

#### Downstream: Go → Quickshell (JSON Lines)
Each message is a single newline-terminated JSON line:

```json
{"type":"metrics","data":{"cpu":14,"cpuTemp":42,"mem":38,"memUsedMb":6120,"memTotalMb":16000,"gpu":5,"gpuTemp":45,"gpuName":"RTX 4070","netDown":142050,"netUp":12400,"disk":42}}
{"type":"weather","data":{"temp":"21°C","condition":"Partly Cloudy","icon":"partly_cloudy_day","humidity":"55%","feelsLike":"20°C","isDay":true,"hourly":[...],"daily":[...]}}
{"type":"display","data":{"available":true,"backend":"ddcutil","brightness":75}}
{"type":"power","data":{"available":true,"active":"balanced","profiles":["power-saver","balanced","performance"]}}
{"type":"nightlight","data":{"available":true,"enabled":true,"temp":4500,"mode":"night"}}
{"type":"recorder","data":{"recording":true,"paused":false,"elapsed":145,"formatted":"02:25"}}
{"type":"preview_palette","data":{"colors":{...},"applied":false}}
```

#### High-Frequency Stream: Cava Audio Data
For Cava, the daemon streams semicolon-separated ASCII strings over a dedicated socket or high-efficiency frame packet:
```text
{"type":"cava","data":"12;45;120;340;560;780;450;230;80;10;"}
```

#### Upstream: Quickshell → Go (Command Requests)
Quickshell writes command JSON lines into `/tmp/matus.sock`:
```json
{"action":"set_brightness","percent":80}
{"action":"set_power_profile","profile":"performance"}
{"action":"set_nightlight","enabled":true,"temp":4000}
{"action":"recolor","path":"/path/to/wall.png","mode":"dark","type":"expressive","sourceIndex":0}
{"action":"preview_recolor","path":"/path/to/wall.png","mode":"dark","type":"expressive","sourceIndex":1}
{"action":"clear_preview_recolor"}
{"action":"fetch_weather","force":true}
{"action":"fetch_lyrics","artist":"Ado","title":"Show","duration":180}
{"action":"record_start","mode":"fullscreen","monitor":"DP-1"}
{"action":"record_stop"}
```

### 4.2 Passive Theme Sync (`colors.json` via inotify)
* **Write:** When a recolor finishes, Go atomically writes `~/.cache/matushell/colors.json`.
* **Read:** In Quickshell, `Theming.qml` watches `colors.json` via `FileView { watchChanges: true }`. When inotify fires, Qt re-reads the file without polling.

### 4.3 CLI Proxy Contract (`matus shell ...`)
The CLI router forwards shell commands directly to Quickshell's native IPC mechanism:
* User runs: `matus shell system setWallpaper /path/to/img.png`
* Go forwards to: `quickshell -c matus ipc call system setWallpaper /path/to/img.png`
* Quickshell `IpcHandler { target: "system" }` receives the call natively.

---

## 5. Phase-by-Phase Migration Roadmap

### Phase 0: Repository Setup, Daemon Skeleton & Supervisor

#### Goals:
1. Create Go module structure under `backend/` (or `cmd/matus`).
2. Build socket server, client connection manager, and CLI router.
3. Build the process supervisor (`matus run`) that launches Quickshell with `libmimalloc.so`.
4. Create `qs.Core` socket client in QML.

#### Detailed Steps:
1. **Initialize Go Module:**
   ```text
   backend/
   ├── go.mod
   ├── go.sum
   ├── cmd/
   │   └── matus/
   │       └── main.go           # CLI Router (run, shell, etc.)
   └── internal/
       ├── server/               # Unix Socket Server (/tmp/matus.sock)
       ├── supervisor/           # Quickshell process runner + env setup
       ├── metrics/              # /proc and /sys pollers
       ├── matugen/              # Palette generation & cache manager
       ├── weather/              # Open-Meteo & geocoding
       ├── lyrics/               # NetEase & LRCLIB fetchers
       ├── display/              # DDC/CI & backlight manager
       ├── power/                # D-Bus power profiles
       ├── nightlight/           # hyprsunset supervisor
       ├── recorder/             # gpu-screen-recorder supervisor
       └── cava/                 # Cava runner & silence filter
   ```
2. **Implement CLI Router (`cmd/matus/main.go`):**
   - `matus run [-v] [-d]`: Start socket server, initialize background engines, and launch `quickshell` supervised.
   - `matus shell <target> <method> [args...]`: Exec `quickshell -c matus ipc call <target> <method> [args...]`.
3. **Supervisor Implementation (`internal/supervisor/supervisor.go`):**
   - Detect `libmimalloc.so` in `/usr/lib/libmimalloc.so` or `/usr/lib64/libmimalloc.so`.
   - Launch Quickshell with `LD_PRELOAD` set to `libmimalloc.so` (fall back to standard if not installed).
   - Forward stdout/stderr and handle clean shutdown on SIGINT/SIGTERM.
4. **QML Socket Connector (`Core/MatusSocket.qml` or `Services/MatusDaemonService.qml`):**
   - Single `Quickshell.Io.Socket` connecting to `/tmp/matus.sock`.
   - Dispatch incoming JSON lines to registered service handlers via signals.
   - Buffer outgoing messages if socket is temporarily reconnecting.

---

### Phase 1: System Metrics, GPU & Network Polling

#### Goals:
Migrate `MatusResourceService`, `MatusGpuService`, and `MatusNetworkUsageService` to Go.

#### Detailed Steps:
1. **Sysfs & Procfs Poller (`internal/metrics/`):**
   - Read `/proc/stat` and compute CPU load from ticks deltas.
   - Read `/proc/meminfo` and compute `memUsage`, `memUsedMb`, `memTotalMb`.
   - Read root disk usage via `golang.org/x/sys/unix.Statfs("/")`.
   - Scan `/sys/class/hwmon/` for CPU package temperature (Package id 0 / Tctl / Tdie).
2. **GPU Poller (`internal/metrics/gpu.go`):**
   - Probe GPU type once at boot: check NVIDIA (`nvidia-smi`) vs Generic DRM cards (`/sys/class/drm/card*/device/gpu_busy_percent`).
   - Generic: Read busy percent from sysfs; read GPU temp from matching hwmon PCI chip.
   - NVIDIA: Query `nvidia-smi` or call NVML.
3. **Network Throughput Poller (`internal/metrics/network.go`):**
   - Read `/proc/net/dev` every second, sum non-loopback bytes, compute rx/tx speed deltas.
4. **Consolidated Metric Broadcast:**
   - Broadcast one merged `{"type":"metrics", "data":{...}}` frame every 2 seconds (or 1s when active).
5. **QML Refactoring:**
   - Slim down `MatusResourceService.qml`, `MatusGpuService.qml`, and `MatusNetworkUsageService.qml` to bind directly to daemon socket properties.
   - Delete all internal `Process`, `sh -c`, `sensors`, `df`, and `FileView` polling loops from these services.

---

### Phase 2: Matugen, Thumbnails & Palette Generation

#### Goals:
Migrate `MatusMatugenService` and wallpaper thumbnailing to Go.

#### Detailed Steps:
1. **Palette & Dry-Run Engine (`internal/matugen/`):**
   - Manage single-flight active recolor: execute `matugen image <path> -j hex --old-json-output --source-color-index <idx>`.
   - Parse JSON output in Go, transform `colors.<role>.<mode>` into `colors.<mode>.<role>`, and atomically write `~/.cache/matushell/colors.json`.
   - Run worker pool for dry-runs: scheme-type previews (9 types) and source-color candidates + trios in parallel.
   - Cache results in `~/.cache/matushell/scheme-previews/` and `~/.cache/matushell/source-colors/`.
2. **Live Carousel Preview Stream:**
   - On `"preview_recolor"` socket message, execute a fast `matugen --dry-run` on the thumbnail image (~30ms) and send `{"type":"preview_palette", "data":{...}}` back over socket.
   - Zero file writes for previews; QML applies palette in-memory instantly.
3. **Thumbnail Generation Pool (`internal/matugen/thumbnails.go`):**
   - Parallel thumbnail worker using Go native imaging or fast `magick` subshell, caching to `~/.cache/matushell/wallthumbs/<hash>.jpg`.
4. **QML Refactoring:**
   - Remove ~750 lines of complex dry-run batch queueing and cache handling from `MatusMatugenService.qml`.
   - Keep `Theming.qml`'s `FileView` watching `colors.json` for persistent theme updates.

---

### Phase 3: Network Services (Weather & Lyrics)

#### Goals:
Migrate `MatusWeatherService` and `MatusLyricsService` networking to Go.

#### Detailed Steps:
1. **Weather Engine (`internal/weather/`):**
   - Resolve location: if empty, fetch IP geolocation from `ip-api.com`; if city name, geocode via Open-Meteo Geocoding API; if lat/long, pass through.
   - Fetch weather forecast from Open-Meteo API using `net/http` with 10s timeout.
   - Cache response in `~/.cache/matushell/weather.json`.
   - Run periodic background ticker (every 30 minutes).
   - Push parsed `{"type":"weather", "data":{...}}` struct to Quickshell.
2. **Lyrics Engine (`internal/lyrics/`):**
   - Handle search and fetch queries from NetEase and LRCLIB APIs in Go.
   - Save LRC files to `~/.cache/matushell/lyrics/<artist> - <title>.lrc`.
   - Maintain `lyrics_map.json` offset preferences.
   - Push lyric text/path to Quickshell.
3. **QML Refactoring:**
   - Delete all `curl` `Process` instances and large `JSON.parse()` blocks from `MatusWeatherService.qml`.
   - Keep `MatusLyricsService.qml` strictly focused on real-time lyric line synchronization against `MatusMprisService.position`.

---

### Phase 4: Hardware & Process Supervision (Display, Power, NightLight, Recorder, Cava)

#### Goals:
Eliminate remaining subprocesses, regex scrapers, and watchdog timers.

#### Detailed Steps:
1. **Display Engine (`internal/display/`):**
   - Probe displays asynchronously on daemon startup (`asdbctl` → `ddcutil detect` → `/sys/class/backlight`).
   - Expose current brightness and available backend over socket immediately on Quickshell connect.
   - Handle DDC rate-limiting cleanly using a Go channel/ticker (500ms debounce) without spawning subshells from QML.
2. **Power Profile Engine (`internal/power/`):**
   - Connect to system D-Bus via `godbus/dbus`.
   - Query `ActiveProfile` and `Profiles` on `org.freedesktop.UPower.PowerProfiles` (or `net.hadess.PowerProfiles`).
   - Listen to `org.freedesktop.DBus.Properties.PropertiesChanged` signals natively.
   - Delete `gdbus monitor` regex scraping process and watchdog timer from `MatusPowerProfileService.qml`.
3. **Night Light Supervisor (`internal/nightlight/`):**
   - Supervise `hyprsunset` child process (start, stop, restart with `--temperature`).
   - Calculate sunset/sunrise schedule in Go.
   - Handle crash recovery and backoff.
4. **Screen Recorder Supervisor (`internal/recorder/`):**
   - Supervise `gpu-screen-recorder` child process.
   - Maintain elapsed recording time ticker in Go; broadcast `{"type":"recorder", "data":{"recording":true,"elapsed":...}}`.
5. **Cava Streamer (`internal/cava/`):**
   - Supervise `cava` child process.
   - Run zero-allocation frame reader, silence hysteresis filter (10 frames), and stream downsampled bar data to socket only while audio is active.

---

### Phase 5: Cleanup, Verification & Documentation

#### Goals:
Clean codebase, format files, and benchmark performance.

#### Detailed Steps:
1. **Delete Obsolete Scripts:**
   - Remove `scripts/internal/clipwatch.sh`, `scripts/internal/wallthumb.sh`, and unnecessary wrappers replaced by Go.
2. **Code & Convention Verification:**
   - Run `./scripts/dev/fix.sh` to ensure all modified QML files adhere to formatting rules.
   - Run `./scripts/dev/check.sh` to verify zero lint/convention errors.
3. **Benchmark & Memory Profiling:**
   - Measure Quickshell RSS memory using `ps aux | grep quickshell` and `smem`.
   - Verify steady-state idle memory remains within **150 MB – 250 MB**.
   - Verify background CPU usage is **< 0.2%**.
   - Verify zero dropped frames during CC / Popout opening animations.
4. **Update Local Documentation:**
   - Update `docs/architecture/system-services.md` and `docs/architecture/startup-and-boot.md` to document the Go daemon interface.

---

## 6. DankMaterialShell vs. Matushell: What to Learn vs. What to Avoid

| Architectural Dimension | DankMaterialShell (Complex) | Matushell (Simple / Ponytail) |
| :--- | :--- | :--- |
| **IPC Mechanism** | Custom gRPC / Protobuf server + binary RPC | **Unix domain socket + newline JSON** |
| **QML Socket Client** | Custom C++ QML plugin (`DankSocket` in `dank-qml-common`) requiring C++ build toolchain | **Pure native `Quickshell.Io.Socket` + `SplitParser` (built into Quickshell core, 0 C++ to write)** |
| **CLI Dispatch** | Complex client-side RPC routing table | **Dumb forwarder to `quickshell ipc call`** |
| **System Services** | Re-implemented Bluetooth, Network, PAM, CUPS, Tailscale in Go | **Keep native Quickshell C++ APIs (Pipewire, UPower, BlueZ)** |
| **Theme Updates** | In-daemon CSS/QML generator + state pusher | **Atomic `colors.json` write + passive `FileView` inotify** |
| **Dependencies** | 40+ external Go packages, heavy CGO bindings | **Standard library first, minimal pure Go dependencies (`godbus`, `sys`)** |

---

## 7. Rollback & Testing Protocol

* **Parallel Run Capability:** During development, keep QML services capable of falling back to mock fixtures or native modes if the socket is disconnected.
* **Testing Command:**
  ```bash
  # Build Go backend
  cd backend && go build -o bin/matus ./cmd/matus

  # Run daemon in debug mode
  ./bin/matus run -v

  # Test CLI commands
  ./bin/matus shell system setWallpaper ~/Pictures/wall.png
  ```
* **Failure Gate:** If the daemon fails or disconnects, Quickshell must display appropriate fallback indicators without crashing or throwing unhandled JS exceptions.

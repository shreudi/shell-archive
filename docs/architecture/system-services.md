# System Services Integration Architecture
`Keywords: services, API, Pipewire, Bluetooth, UPower, Battery, Network, Daemon, Go, socket, IPC, wallpaper, matugen, weather, lyrics, display, powerprofiles, cava, recorder, nightlight, screencopy, keyboard_locks, cliphist, colorpicker`

Matushell integrates with system services using a clean hybrid model:
1. **Native Quickshell C++ APIs** for Wayland protocols, Pipewire audio, UPower battery, and BlueZ Bluetooth.
2. **Go Backend Daemon (`matus`)** over `$XDG_RUNTIME_DIR/matus.sock` (fallback `/tmp/matus.sock`) for metrics polling, I2C/DDC bus access, HTTP fetching, heavy JSON parsing, Matugen worker pools, hardware listeners, and process lifecycle supervision.

---

## 1. Integration Priority Ladder

```
1. Quickshell API    → Direct, reactive property bindings (Pipewire, UPower, BlueZ, Wayland)
2. Go Daemon Socket  → Streaming metrics, hardware supervision, networking, worker pools ($XDG_RUNTIME_DIR/matus.sock)
3. FileView          → Passive inotify watching of persistent disk state (colors.json, uptime)
4. Process (One-shot)→ Rare standalone helper CLI invocations (e.g. bluetoothctl pair, yad)
5. JavaScript Logic  → UI mapping, layout calculations, and timestamp synchronization
```

> **RULE:** Never spawn a `Process` or start a polling `Timer` in QML for tasks handled by native Quickshell APIs or the Go backend daemon.

---

## 2. Service-Specific Backends

### 2.1 Audio (`MatusAudioService`)
*   **Backend:** `Quickshell.Services.Pipewire` + `PwObjectTracker`.
*   **Rule:** Do not poll `wpctl`. Watch reactive properties on the default sink and default source.
*   **Write Pattern:** Direct property writes: `Pipewire.defaultAudioSink.audio.volume = value`.

### 2.2 Battery (`MatusBatteryService`)
*   **Backend:** `Quickshell.Services.UPower`.
*   **Properties:** Access `UPower.displayDevice` for percentage and state. Access per-device health via `UPower.devices`.
*   **Rule:** Do not parse `/sys/class/power_supply/` manually; use the native UPower API.
*   **Test Mode:** `TestMode` enum (`Off`, `Low`, `Normal`, `Charging`) toggled by flipping `property int testMode`. Serves static fixtures so battery UI can be tested on desktop machines.

### 2.3 Display Brightness (`MatusDisplayService`)
*   **Backend:** Managed by the Go daemon (`internal/display`), communicating via `/tmp/matus.sock`.
*   **Probing:** Asynchronous multi-tier hardware probe at daemon startup (`asdbctl` → `ddcutil detect` → `/sys/class/backlight`).
*   **Write Pattern:** QML calls `MatusDaemonService.send("set_brightness", { percent: ... })`. The Go daemon writes via unprivileged logind D-Bus (`org.freedesktop.login1.Session.SetBrightness`, zero forks), falling back to a direct sysfs write; DDC/CI writes are channel-debounced (500ms). Nothing blocks QML.

### 2.4 Power Profile & CPU (`MatusPowerProfileService`)
*   **Backend:** Managed by the Go daemon (`internal/power`) via native system D-Bus (`godbus/dbus`).
*   **D-Bus Subscriptions:** Connects to `org.freedesktop.UPower.PowerProfiles` / `net.hadess.PowerProfiles` and listens to `org.freedesktop.DBus.Properties.PropertiesChanged` signals; falls back to sysfs cpufreq governors.
*   **Performance:** Zero `gdbus monitor` regex scraping processes and zero watchdog timers in QML.

### 2.5 Bluetooth (`MatusBluetoothService`)
*   **Backend:** Hybrid:
    *   `Quickshell.Bluetooth` API for adapter state, capability flags (`pairable`/`discoverable`), device enumeration, reactive paired/connected/name tracking, trust (`device.trusted = true`), connect/disconnect, and forget.
    *   `Process` running `bluetoothctl pair` **only to initiate pairing** (since Quickshell API has no interactive pairing agent).
*   **Rule (bond gate):** Poll `findDevice(addr).paired` after `bluetoothctl pair` exits to confirm bonding before marking successful.
*   **Rule (pre-trust):** Set `device.trusted = true` natively before every `connect()`.

### 2.6 System Clock (`Clock.qml`)
*   **Backend:** `Quickshell.SystemClock`.
*   **Rule:** Bind directly to `SystemClock.date` with appropriate precision (`Minutes` for bar widgets; `Hours` for date displays).

### 2.7 Wallpaper Management (`MatusWallpaperService`)
*   **Backend:** Go daemon (`internal/matugen/thumbnails.go`) handles asynchronous thumbnail generation into `~/.cache/matushell/wallthumbs/<hash>.jpg` via `ThumbnailPool`.
*   **Thumbnails:** Keyed by djb2 hash of absolute path. `ensureThumb` sends `{"action":"ensure_thumb", "path":...}` to the daemon.
*   **Resilience symlink:** `~/.config/matushell/current` is updated atomically by the Go daemon during recolor.

### 2.8 Resources (`MatusResourceService`)
*   **Backend:** Streamed by the Go daemon (`internal/metrics`) over `/tmp/matus.sock`.
    *   **CPU:** `/proc/stat` delta ticks + prioritized `/sys/class/hwmon` package temperature (`Package id 0` / `Tctl` / `Tdie`).
    *   **Memory:** `/proc/meminfo` parsing calculating `memUsage`, `memUsedMb`, `memTotalMb`.
    *   **Disk:** Native standard library `syscall.Statfs("/")`.
*   **Sampling:** 2s idle interval; dynamic 1s interval when SystemMonitor popout is open.
*   **Properties:** `cpuUsage`, `memUsage`, `diskUsage`, `cpuTemp`, plus 60-sample rolling histories.

### 2.9 GPU (`MatusGpuService`)
*   **Backend:** Streamed by the Go daemon (`internal/metrics/gpu.go`) over `/tmp/matus.sock`.
    *   **Detection:** Probes Nvidia (`nvidia-smi`) and generic DRM GPUs (`/sys/class/drm/card*` + `gpu_busy_percent` + hwmon temps).
    *   **Selection:** Monitored GPU switching supported via `set_gpu_selection`.
*   **Properties:** `gpuUsage`, `gpuTemp`, `gpuList`, `gpuType`, plus 60-sample histories.

### 2.10 Network Usage (`MatusNetworkUsageService`)
*   **Backend:** Streamed by the Go daemon (`internal/metrics/network.go`) over `/tmp/matus.sock`.
*   **Sampling:** Delta byte rates calculated from `/proc/net/dev` across all non-loopback interfaces.
*   **Properties:** `downloadSpeed`, `uploadSpeed`, `downloadTotal`, `uploadTotal`, and 60-sample speed histories.

### 2.11 Matugen & Palette Engine (`MatusMatugenService`)
*   **Backend:** Managed by the Go daemon (`internal/matugen`).
*   **Palette Generation:** Daemon runs single-flight recoloring, transforms JSON dumps into `colors.<mode>.<role>`, and writes atomic `~/.cache/matushell/colors.json`. `Theming.qml` passively watches `colors.json` via inotify `FileView`.
*   **Live Preview Stream:** Carousel previews trigger `preview_recolor` in Go (`matugen --dry-run` on thumbnails in ~30ms), streaming `preview_palette` JSON back over socket with zero disk writes.
*   **Worker Pools:** Parallel worker pool for 9 scheme types, source colors, and trios cached in `~/.cache/matushell/scheme-previews/` and `source-colors/`.
*   **Overrides:** Persisted source index map in `~/.cache/matushell/source-indexes.json`.

### 2.12 Weather (`MatusWeatherService`)
*   **Backend:** Managed by the Go daemon (`internal/weather`).
*   **Features:** Open-Meteo API forecasts, IP-API geolocation fallback, Open-Meteo geocoding, 24h hourly and 7-day daily forecasts, disk caching (`~/.cache/matushell/weather.json`), 30-minute background ticker.

### 2.13 Lyrics (`MatusLyricsService`)
*   **Backend:** Managed by the Go daemon (`internal/lyrics`).
*   **Features:** Multi-tier search fallback (NetEase → LRCLIB), disk caching in `~/.cache/matushell/lyrics/`, LRC timestamp parsing, `lyrics_map.json` offset preferences. QML handles real-time position sync against MPRIS.

### 2.14 Night Light (`MatusNightLightService`)
*   **Backend:** Supervised by the Go daemon (`internal/nightlight`).
*   **Features:** Supervises `hyprsunset` child process with crash recovery and temperature control.

### 2.15 Screen Recorder (`MatusRecorderService`)
*   **Backend:** Supervised by the Go daemon (`internal/recorder`).
*   **Features:** Supervises `gpu-screen-recorder` child process, maintains 1-second elapsed recording ticker, handles pause/resume/stop.

### 2.16 Audio Visualiser / Cava (`MatusCavaService`)
*   **Backend:** Supervised by the Go daemon (`internal/cava`).
*   **Features:** Supervises `cava` child process, performs silence hysteresis filtering (10-frame threshold), and streams downsampled bar data over socket only while audio is active.

### 2.17 Clipboard Management & Watcher (`backend/internal/clipboard`)
*   **Backend:** Managed by the Go daemon (`internal/clipboard`).
*   **History & Decoding:** `get_clipboard_history`, `delete_clipboard_entry`, and `wipe_clipboard` actions delegate `cliphist` enumeration, entry deletion, and fast in-memory image decoding directly to the Go daemon over socket (zero QML subshell forks or awk pipelines).
*   **Image Notifications:** Supervises `wl-paste --type image --watch matus clipnotify`, deduplicates hashes, respects ScreenSnip suppression lock, writes cached previews to `/tmp/matushell/clipboard-notif/`, and dispatches notification toasts.

### 2.18 Game Mode (`MatusGamemodeService`)
*   **Backend:** Coordinates shell states (DND, idle inhibit, shell-on-fullscreen, CAVA, wallpaper) plus one-shot `hyprctl eval` spawns that apply Hyprland overrides via `hl.config({...})`. Restore is a single `hyprctl reload`.

### 2.19 Screen Snipper & Screencopy (`backend/internal/screenshot`)
*   **Backend:** Native Wayland `zwlr_screencopy_manager_v1` protocol client implemented directly in Go.
*   **Architecture:** Uses POSIX shared memory (`memfd`) buffers and in-memory strided row blitting to crop regions in `<1ms`, encoding straight to PNG and copying to the Wayland clipboard in memory. Completely replaces legacy `grim -t ppm` disk dumps and `magick` subshell forks.

### 2.20 Hardware Keyboard Locks (`backend/internal/keyboard`)
*   **Backend:** Linux `evdev` (`/dev/input/event*`) hardware listener with `/sys/class/leds` inotify fallback.
*   **Architecture:** Broadcasts authoritative `keyboard_locks` frames (`capsLock`, `numLock`, `scrollLock`) immediately on boot and on every hardware LED state transition, eliminating boot subshells and blind boolean toggling in QML.

### 2.21 Screen Color Picker (`backend/internal/screenshot` & `Modules/AreaPicker/ColorPicker`)
*   **Backend:** 1-pixel region screencopy via Go daemon socket (`pick_color`) paired with the `loupe.frag` magnifier shader. Replaces standalone `hyprpicker` process invocations.

### 2.22 Notes (`MatusNotesService`)
*   **Backend:** Direct `FileView` + `JsonAdapter` persistence to `~/.cache/matushell/notes.json` (pattern: MatusNotificationService).
*   **Model:** `{ id, title, body, color, updatedAt }` array; CRUD via `addNote()` / `updateNote()` / `removeNote()`.
*   **Write pattern:** Mutations update entries in place, then reassign the array (re-triggers bindings); a 300ms restartable timer coalesces typing bursts into one disk write. Sole writer, no `watchChanges` (hot-reload parse-wipe gotcha); saves are blocked until a clean load so a corrupt file is never overwritten with empty defaults. Not anchored in `MatusStartService` — instantiates on first dashboard notes view open, state survives warm-loader flushes for the session.

### 2.23 Todo Checklist (`MatusTodoService`)
*   **Backend:** Direct `FileView` + `JsonAdapter` persistence to `~/.cache/matushell/todo.json`.
*   **Model:** `{ id, text, done }` checklist array; `addTask()` (prepends) / `toggleTask()` / `removeTask()` / `clearDone()`, plus derived `doneCount` for header badges.
*   **Write pattern:** Same array-reassign + 300ms coalescing timer as notes. Not anchored in `MatusStartService`.

### 2.24 Alarm (`MatusAlarmService`)
*   **Backend:** Direct `FileView` JSON persistence to `~/.cache/matushell/alarms.json` (`setText` with `blockWrites` for synchronous writes); the same `canSave` clean-load gate as notes (§2.22) — a corrupt file is kept on disk and saves stay blocked instead of being wiped by the next mutation.
*   **Model:** `{ id, label, time "HH:mm", enabled, days (Mon-based ints, empty = one-shot), lastFiredKey }` array; `addAlarm()` / `updateAlarm()` / `deleteAlarm()` / `toggleAlarm()`.
*   **Scheduling:** One re-armed one-shot `fireTimer` holds the next occurrence across all alarms. Its interval is capped at 60s and re-checked against `Date.now()` per expiry — Qt timers are monotonic and would fire hours late after suspend (gotchas §23). One-shots auto-disable after firing (`lastFiredKey` guards double-rings).
*   **Ring path:** `MatusAlerts.sound()` + `MatusAlerts.notify()` (critical urgency), 5-min auto-stop. Anchored in `MatusStartService` so alarms fire without the clock view ever opening.

### 2.25 Timer (`MatusTimerService`)
*   **Backend:** Wall-clock anchored — `targetTimestamp = now + remainingMs`. Recomputes `remainingMs` from `Date.now()`, so countdown and completion notify stay mathematically accurate across suspend/resume.
*   **Lifecycle & Retain Pattern:** Exposes headless `retain()` and `release()` methods tracking `retainedCount`. Ticks at **250ms** when visible in the active UI (`retainedCount > 0`) for smooth ring animation, and automatically steps down to **1000ms** (1 Hz) when running in the background while the popout is closed.
*   **Behavior:** Overrun counts negative (`overflowing` + error-colored ring), `addMinute()` extends a running timer. `formatTime()` wraps `MatusTime.formatClock` with the sign. Alert path via `MatusAlerts`.

### 2.26 Stopwatch (`MatusStopwatchService`)
*   **Backend:** Wall-clock accumulation (`accumulatedMs + now - startTimestamp`). Pause folds elapsed into `accumulatedMs`. Display format keeps centiseconds (own formatter — diverges from `MatusTime`). No persistence.
*   **Lifecycle & Retain Pattern:** Exposes `retain()` and `release()` methods. Ticks at **33ms (~30 FPS)** when actively displayed in the UI (`retainedCount > 0`), and automatically steps down to **1000ms (1 Hz)** in the background while the popout is closed.

### 2.27 Pomodoro (`MatusPomodoroService`)
*   **Backend:** Wall-clock elapsed seconds on a 1000ms tick; `completeSession()` flips focus/break, counts rotations, and auto-continues when enabled. Focus/break durations settable (floor 60s); shared formatting/alert helpers as timer.

---

## 3. Keyboard & OSD Architecture
To prevent duplicate keypresses on laptop media keys (where `XF86Audio*` is handled natively by wireplumber, but brightness `XF86MonBrightness*` is not), the shell uses a split input architecture:

*   **Audio (Reactive):** Do not bind `XF86Audio*` keys in Hyprland. Let wireplumber handle the hardware change. `Osd.qml` watches `MatusAudioService` volume properties and reactively shows the OSD overlay.
*   **Brightness (Reactive):** Bind brightness keys in Hyprland to triggers that call `MatusDisplayService.setBrightness()` only — no direct OSD call. `Osd.qml` watches `MatusDisplayService.brightness` reactively, so the OSD fires from the daemon-driven property change and also covers external changes (ACPI Fn keys, sysfs modifications polled by the daemon, logind).
*   **Keyboard Locks (Reactive):** Caps Lock and Num Lock OSD notifications bind directly to `MatusDaemonService`'s `keyboardLocksReceived` signal. The daemon's `evdev` watcher guarantees state accuracy across hotplugged keyboards, VM window switches, and compositor shortcuts without local boolean state guessing.
*   **Slider Suppression:** Sliders in the Control Center call `suppressOsd()` on the service before modifying values. This suppresses the floating OSD overlay when the user is already looking at the slider.
*   **Startup Suppression:** A 2-second startup timer suppresses all OSD notifications to prevent false popups while services query initial hardware states.

---

## 4. Quick-Reference Decision Table

| Target Task | Integration Choice | Code Pattern |
|---|---|---|
| Read Audio Volume / Mute | **Pipewire API** | `Connections { target: Pipewire.defaultAudioSink.audio }` |
| Set Audio Volume / Mute | **Pipewire API** | `sink.audio.volume = val` |
| List Bluetooth Devices | **Bluetooth API** | `Bluetooth.defaultAdapter.devices` |
| Connect Bluetooth Device | **Bluetooth API** | `device.trusted = true` then `device.connect()` (reactive state) |
| Initiate Bluetooth Pairing | **Process (One-shot)** | `["bluetoothctl", "pair", addr]` (verify bond via `device.paired` after) |
| Trust Bluetooth Device | **Native API** | `device.trusted = true` |
| Read / Set Brightness | **Go Daemon Socket** | `MatusDaemonService.send("set_brightness", { percent })` |
| Read / Set Power Profile | **Go Daemon Socket** | `MatusDaemonService.send("set_power_profile", { profile })` |
| Stream System Metrics | **Go Daemon Socket** | `MatusDaemonService` → `{"type":"metrics", ...}` |
| Stream CAVA Audio Bars | **Go Daemon Socket** | `MatusDaemonService` → `{"type":"cava", ...}` |
| Read Weather Forecast | **Go Daemon Socket** | `MatusDaemonService.send("fetch_weather")` |
| Fetch Synced Lyrics | **Go Daemon Socket** | `MatusDaemonService.send("fetch_lyrics", ...)` |
| Supervise Screen Recorder | **Go Daemon Socket** | `MatusDaemonService.send("record_start" / "record_stop")` |
| Supervise Night Light | **Go Daemon Socket** | `MatusDaemonService.send("set_nightlight", ...)` |
| Generate Wallpaper Thumbnail | **Go Daemon Socket** | `MatusDaemonService.send("ensure_thumb", { path })` |
| Generate Color Palette | **Go Daemon Socket** | `MatusDaemonService.send("recolor", ...)` |
| Watch Clipboard Images | **Go Daemon** | Supervised `wl-paste --watch` in Go daemon |
| Retrieve Clipboard History | **Go Daemon Socket** | `MatusDaemonService.send("get_clipboard_history")` |
| Capture Screen Snip | **Go Daemon / Screencopy** | `MatusDaemonService.send("snip_region", ...)` (`zwlr_screencopy_manager_v1`) |
| Read Keyboard Lock State | **Go Daemon Socket** | `Connections { target: MatusDaemonService; function onKeyboardLocksReceived(data) ... }` |
| Pick Screen Color | **Go Daemon / Screencopy** | `MatusDaemonService.send("pick_color", ...)` or `ColorPickerOverlay` |
| Read Battery State | **UPower API** | `UPower.displayDevice.percentage` |
| Display Clock / Date | **SystemClock API** | `SystemClock { precision: SystemClock.Seconds }` |
| Evaluate Math (Launcher) | **Process (One-shot)** | `Process { command: ["qalc", "-t", expr] }` (300ms debounced) |
| Pick Wallpaper Folder | **Process (One-shot)** | `MatusYadService.pick({ directory: true }, cb)` |

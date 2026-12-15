# System Services Integration Architecture (`quickshell/Services/` & `quickshell/Core/`)

<!--
Agent Navigation Card:
- Domain: System Services, Hardware Integrations, and Backend IPC Bridges
- Socket: `$XDG_RUNTIME_DIR/matus.sock` (fallback `/tmp/matus.sock`)
- Primary Code Locations: `quickshell/Services/`, `quickshell/Core/`, `backend/internal/`
- Key Singletons: `MatusDaemonService`, `MatusAudioService`, `MatusNetworkService`, `MatusTaskbarService`, `MatusResourceService`, `MatusStartService`
- Related Docs: .agents/docs/backend/architecture.md, .agents/docs/backend/ipc-protocol.md, .agents/docs/backend/cli-reference.md, .agents/docs/architecture/ipc-and-cli.md, .agents/docs/architecture/startup-and-boot.md
- Relevant Skills: code-structure, backend-dev
-->

## 1. Integration Priority Ladder

Matushell separates system interactions across an explicit 5-tier integration ladder:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ 1. Native Quickshell C++ API                                                │
│    Direct, reactive Qt property bindings (Pipewire, UPower, BlueZ, Wayland) │
├─────────────────────────────────────────────────────────────────────────────┤
│ 2. Go Daemon Socket ($XDG_RUNTIME_DIR/matus.sock)                           │
│    Metrics, CAVA streaming, DDC/CI, Matugen worker pools, Screencopy        │
├─────────────────────────────────────────────────────────────────────────────┤
│ 3. Passive FileView (inotify)                                               │
│    Passive file watchers for persistent state (colors.json, /proc/uptime)   │
├─────────────────────────────────────────────────────────────────────────────┤
│ 4. One-Shot Process                                                         │
│    Strictly isolated external CLI tasks (bluetoothctl pair, yad dialogs)    │
├─────────────────────────────────────────────────────────────────────────────┤
│ 5. QML JavaScript Logic                                                     │
│    UI data mapping, layout math, and time string formatting                 │
└─────────────────────────────────────────────────────────────────────────────┘
```

> **CRITICAL RULE:** Never spawn a `Process` or run a polling `Timer` in QML for tasks handled by native Quickshell APIs or the Go daemon.

---

## 2. Complete Service Catalog

### 2.1 Core Daemon Gateway (`MatusDaemonService.qml`)
- **Backend:** `Quickshell.Io.Socket` connecting to `$XDG_RUNTIME_DIR/matus.sock`.
- **Framing:** `SplitParser` with delimiter `\n` to process newline-delimited JSON messages.
- **Auto-Reconnect:** Active bounce with a 1500ms `Timer` on socket disconnect.
- **Signals:** Emits domain-specific typed signals (`metricsReceived`, `cavaReceived`, `displayReceived`, `weatherReceived`, `powerReceived`, `nightlightReceived`, `recorderReceived`, `keyboardLocksReceived`, `lyricsReceived`, `clipboardReceived`, `clipboardImageDecoded`) and `messageReceived(type, data)` for dynamic daemon events.

### 2.2 Audio System (`MatusAudioService.qml`)
- **Backend:** `Quickshell.Services.Pipewire` + `PwObjectTracker`.
- **Behavior:** Binds reactively to `Pipewire.defaultAudioSink` and `defaultAudioSource`.
- **Write Pattern:** Direct property assignment (`sink.audio.volume = val`).
- **OSD Integration:** OSD reacts to Pipewire volume changes via `Connections`; CC sliders call `suppressOsd()` to avoid redundant popups.

### 2.3 Network & Connectivity (`MatusNetworkService.qml`)
- **Backend:** `Quickshell.Services.Network` (NetworkManager integration).
- **Properties:** Wi-Fi active SSID, signal strength, access points model, ethernet link state.
- **Scanning:** Gated by scan cooldown timers to prevent NetworkManager spam.

### 2.4 Bluetooth Subsystem (`MatusBluetoothService.qml`)
- **Backend:** Hybrid `Quickshell.Bluetooth` (device discovery/connections) + one-shot `bluetoothctl pair` for initial pairing handshake.
- **Pre-Trust:** Automatically sets `device.trusted = true` before calling `connect()`.

### 2.5 Battery & Power Supply (`MatusBatteryService.qml`)
- **Backend:** `Quickshell.Services.UPower`.
- **Properties:** `UPower.displayDevice` for percentage and charging state.
- **Test Mode:** Includes `testMode` enum (`Off`, `Low`, `Normal`, `Charging`) to test battery UI on AC desktop rigs.

### 2.6 Power Profiles & CPU Governors (`MatusPowerProfileService.qml`)
- **Backend:** Go daemon (`internal/power`) over D-Bus `net.hadess.PowerProfiles` / `org.freedesktop.UPower.PowerProfiles`.
- **Profiles:** `performance`, `balanced`, `power-saver`.

### 2.7 Hardware Display Brightness (`MatusDisplayService.qml`)
- **Backend:** Go daemon (`internal/display`) querying DDC/CI buses via `ddcutil`.
- **Control:** Zero-overhead brightness adjustments over socket without freezing QML.

### 2.8 System Taskbar & Window Tracking (`MatusTaskbarService.qml`)
- **Backend:** `Quickshell.Wayland.ToplevelManager` + `DesktopEntries`.
- **Features:** Reactive window tracking, pinned app persistence, `.desktop` heuristic matching, window state manipulation, and `$HOME` working directory launch safety.

### 2.9 Polkit Privilege Escalation (`MatusPolkitService.qml`)
- **Backend:** `Quickshell.Services.Polkit.PolkitAgent`.
- **Features:** Intercepts authentication requests, registers the interactive auth dialog.

### 2.10 User Profile & Avatar (`MatusFaceService.qml`)
- **Backend:** File resolution for `~/.face` and `~/.face.icon`; triggers image selector via `MatusYadService`.

### 2.11 System Identity & Uptime (`MatusSystemService.qml`)
- **Backend:** `/etc/os-release` parsing for distro name and logo; passive uptime calculation from `/proc/uptime`.

### 2.12 System Metrics & Resources (`MatusResourceService.qml` & `MatusGpuService.qml`)
- **Backend:** Go daemon (`internal/metrics`) streaming CPU (`/proc/stat`), RAM (`/proc/meminfo`), Disk (`statfs`), GPU (`nvidia-smi` / DRM sysfs), and Network rates (`/proc/net/dev`).
- **History Buffers:** 60-sample rolling history arrays for resource charts.

### 2.13 Material You & Palette Engine (`MatusMatugenService.qml`)
- **Backend:** Go daemon (`internal/matugen`) running Matugen CLI, caching 16-color scheme previews, and generating thumbnail pools.
- **Palette Watcher:** `Theming.qml` passively watches `~/.cache/matushell/colors.json` via inotify `FileView`.

### 2.14 Synchronized Lyrics (`MatusLyricsService.qml`)
- **Backend:** Go daemon (`internal/lyrics`) racing six lyric providers via `dux-go/lyrics`; parses millisecond LRC timestamps with local disk caching.

### 2.15 Weather Forecasts (`MatusWeatherService.qml`)
- **Backend:** Go daemon (`internal/weather`) querying Open-Meteo with IP-API geolocation and 30-minute disk cache.

### 2.16 CAVA Audio Visualizer (`MatusCavaService.qml`)
- **Backend:** Go daemon (`internal/cava`) supervising `cava` child process; reference-counted stream lifecycle (`cava_retain` / `cava_release`).

### 2.17 Productivity Timers (`Alarm`, `Timer`, `Stopwatch`, `Pomodoro`)
- **Singletons:** `MatusAlarmService`, `MatusTimerService`, `MatusStopwatchService`, `MatusPomodoroService`.
- **Lifecycle:** Anchored in `MatusStartService.qml`; run continuously in the background even when Dashboard popout is closed.

### 2.18 Display Night Light (`MatusNightLightService.qml`)
- **Backend:** Go daemon (`internal/nightlight`) managing display color temperature in Kelvin and sunrise/sunset scheduling.
- **Lifecycle:** Not refcount-gated — `retain()`/`release()` are documented no-ops kept for `MatusServiceRef` compatibility. The 60s schedule evaluation timer runs ungated whenever night light is enabled (`nightLightEnabled && available`), so scheduled transitions apply headless.

### 2.19 Game Mode & Animation Suppression (`MatusGamemodeService.qml`)
- **Backend:** Toggles Hyprland animations, blur, and decorations via `hyprctl` for maximum gaming performance.

### 2.20 Idle & Keep-Awake Inhibitor (`MatusIdleService.qml`)
- **Backend:** `Quickshell.Wayland.IdleMonitor` + `Quickshell.Wayland.IdleInhibitor`; handles screen-off, lock requests, and sleep inhibitor toggling.

### 2.21 Notifications Subsystem (`MatusNotificationService.qml` & `NotifData.qml`)
- **Backend:** `Quickshell.Services.Notifications.NotificationServer`; maintains active popup queue, dismiss timers, DND mode, and persistent notification history.

### 2.22 Screen Recorder Service (`MatusRecorderService.qml`)
- **Backend:** Go daemon (`internal/recorder`) wrapping `gpu-screen-recorder`; manages active recording state, timer, and file outputs.

### 2.23 Wallpaper Management (`MatusWallpaperService.qml`)
- **Backend:** Wallpaper discovery (static + animated), dynamic carousel previews, transition animations, and Matugen auto-recolor dispatch.
- **ALL wallpapers delegate to skwd-walld** (through the Go `internal/skwd` subsystem) — delegation is type-agnostic and gated purely on parallax: `delegated()` = enabled ∧ no parallax. Parallax off → walld renders everything beneath the unmapped `matushell:wallpaper` surface (`wall.apply` type derived in Go: stills `"static"`, videos `"video"`, GIFs content-probed); parallax on → `WallpaperContent.qml` renders stills only (animated degrade to their poster frame; both pickers exclude/hide animated sources). The surface visibility contract is `walldRendering` (connected ∧ render-ready-or-pending ∧ no preview): `WallpaperContent` unmaps while it holds and re-maps over the daemon-extracted poster frame on every preview, parallax toggle, or walld failure — never a black desktop. Carousel previews show the daemon's extracted static frame (`<hash>_poster.jpg`) so scrolling never churns decoders, and the service HOLDS the preview until walld confirms the apply, so the swap happens entirely beneath the hidden surface. matushell sends `wall.set_paused` only for its own gating (session lock, screen-off, eco pause; a no-op for stills) — walld watches fullscreen/audio itself (armed by the config integration: `playback.fullscreen = true` with per-`"display"` scope, since walld ships it off by default); while delegation does not hold (parallax, disabled / Game Mode) the shell fully unloads walld (`skwd_shutdown`) and a delegated apply resumes it on demand (daemon clears its respawn suppression and spawns; reconciliation re-applies the wallpaper). Requires `skwd-walld` for wallpaper rendering and `ffmpeg` for frame extraction (missing ffmpeg degrades GIFs to an ImageMagick thumb; a missing walld degrades to the poster still).

### 2.24 Sticky Notes & Todo Management (`MatusNotesService.qml` & `MatusTodoService.qml`)
- **Backend:** Persistent desktop Markdown notes and checklist task data stored in JSON caches.

### 2.25 External Dialog Launcher (`MatusYadService.qml`)
- **Backend:** Launches isolated native `yad` file, font, and color pickers for user avatar configuration and wallpaper directory selection.

### 2.26 Network Telemetry (Dormant — `MatusNetworkUsageService.qml`)
- **Backend:** Historical per-interface bandwidth tracking. Kept in codebase for future network telemetry widgets.

### 2.27 Sound Effects Service (`MatusSoundService.qml`)
- **Backend:** Boot-anchored (`MatusStartService.sound`), asynchronously lazy-loaded `QtMultimedia.SoundEffect` pool (`soundPoolLoader`, gated on `MatusConfig.services.sound.enabled && MatusOverlays.shellReady`) backed by 48 kHz 16-bit mono PCM `.wav` assets, live `MediaDevices.defaultAudioOutput` sink binding (inside the `Loader`), and 2-voice round-robin `SoundVoicePool` for rapid UI sounds (`pw-play` kept only as fallback for custom file paths). See [sound-effects.md](sound-effects.md) for full architecture, usage, and asset rules.

---

## 3. Core Helper Singletons (`quickshell/Core/`)

| Singleton | Path | Purpose |
| :--- | :--- | :--- |
| `Theming` | `quickshell/Core/Theming.qml` | Master design tokens, color roles, transparency helpers (`withAlpha`), scaling multipliers. |
| `MatusConfig` | `quickshell/Core/MatusConfig.qml` | Persistent configuration, JSON schema, Hyprland ignore_alpha injector. |
| `MatusMotion` | `quickshell/Core/MatusMotion.qml` | M3 duration tiers, standard/emphasized easing curves, spring constants. |
| `MatusOverlays` | `quickshell/Core/MatusOverlays.qml` | Module registry, popup counter (`activePopups`), toggle signals. |
| `MatusOsdModel` | `quickshell/Services/MatusOsdModel.qml` | Single reactive OSD watcher (audio/brightness/battery/network/bt/layout/locks/theme/external) — both the OSD window and the DynamicIsland rest state render its state. Gates all shows on fullscreen suppression (`appearance.osdFullscreenPopups` toggle + Game Mode `disableShellOnFullscreen`). Standalone windows are top/bottom-only (never sideways); with a vertical bar and no floating island they clear only the frame. Island faces own their OSD while `bar.island.osd` + island active. |
| `MatusTime` | `quickshell/Core/MatusTime.qml` | Time, timestamp, and duration formatting utilities (`formatSeconds`, `formatClock`). |
| `MatusDebounce` | `quickshell/Core/MatusDebounce.qml` | Centralized debounce timers for window listeners and IPC bursts. |
| `MatusLogger` | `quickshell/Core/MatusLogger.qml` | Leveled logging utility (`log`, `warn`, `error`). |
| `MatusState` | `quickshell/Core/MatusState.qml` | Global state flags (`sessionLocked`, `overviewActive`, etc.). |
| `MatusServiceRef` | `quickshell/Core/MatusServiceRef.qml` | Declarative retain/release lifecycle reference for consumer-gated services. |
| `MatusHyprlandState` | `quickshell/Core/MatusHyprlandState.qml` | Reactive Hyprland workspace/window state (`monitorHasWindows`, active workspace/monitor tracking). |
| `MatusEditMode` | `quickshell/Core/MatusEditMode.qml` | Desktop right-click menu and background-widget edit mode state coordinator. |
| `MatusWidgetRegistry` | `quickshell/Core/MatusWidgetRegistry.qml` | Registry of desktop background widget metadata, categories, and config paths. |

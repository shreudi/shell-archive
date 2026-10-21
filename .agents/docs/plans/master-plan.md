# Matushell Master Optimization & Architecture Roadmap

<!--
Agent Navigation Card:
- Domain: Master Optimization Roadmap & Architectural Milestones
- Status: Living Roadmap (Completed Milestones + Open Work Packages)
- Primary References: duxlabs-dev/dux-shell, pctrade/end4-pC, caelestia-dots/shell, liixini/skwd-deck, liixini/skwd-paper
- Related Docs: .agents/docs/constraints/performance.md, .agents/docs/backend/architecture.md, .agents/docs/architecture/unified-shell.md
- Relevant Skills: prime, code-structure
-->

## 1. Overview & Operating Directives

This document is Matushell's consolidated strategic engineering roadmap. It aggregates all completed historical migration milestones for cross-reference while tracking open, high-impact optimizations across the Go daemon, QML frontend, and GPU shader pipelines.

### Core Directives for Implementing Agents
1. **Code is the Single Source of Truth:** Never trust plans blindly. Always verify current file states before modifying code.
2. **The Ponytail Principle:** The shortest working diff that satisfies requirements wins. Prefer native platform features and standard library over custom abstractions.
3. **Zero-Fork Invariant:** Steady-state desktop use must maintain **0 process forks per minute**. All heavy operations route through the Go daemon socket (`$XDG_RUNTIME_DIR/matus.sock`).
4. **8ms Frame Budget:** The single-threaded QML event loop must remain free of blocking I/O, heavy JSON parsing, and un-gated GPU offscreen layers.

---

## 2. Completed Milestones (Verified Cross-Reference Record)

### 2.1 Go Backend Daemon & Supervisor (`backend/`)
- [x] **Daemon Bootstrap & Supervisor:** `cmd/matus/` launches `$XDG_RUNTIME_DIR/matus.sock` server, manages lifecycle, and supervises Quickshell child process with `mimalloc` detection.
- [x] **IPC Wire Protocol:** Newline-delimited JSON (`ndjson`) with per-connection write mutexes (`clientConn { conn, mu }`) preventing stream interleaving.
- [x] **System Metrics Collector:** Zero-allocation in-place parsing of `/proc/stat`, `/proc/meminfo`, `/proc/net/dev`, `statfs`, sysfs DRM, and `nvidia-smi` sleep gating.
- [x] **CAVA Visualizer Engine:** Reference-counted child process management (`cava_retain`/`cava_release`), pre-allocated scratch buffers, and silence hysteresis.
- [x] **Material You / Matugen Engine:** In-process wallpaper thumbnail generation via Go `image/png`, 16-color scheme preview worker pools, and atomic `colors.json` exporter.
- [x] **Native Wayland Screencopy & Color Picker:** Native `zwlr_screencopy_manager_v1` Wayland client (`dux-go`), anonymous POSIX shared memory pools (`memfd_create`), row-strided memory blitting, in-memory PNG encoding, and pixel loupe sampling (`< 15ms` total latency, 0 CLI forks).
- [x] **Clipboard History Subsystem:** Delegated `cliphist` enumeration, in-memory image thumbnail decoding, delete/wipe actions, and deduplicated notification toast hooks.
- [x] **Hardware Brightness & D-Bus Power:** DDC/CI monitor scanning (`ddcutil`), unprivileged logind D-Bus brightness writes, and system D-Bus `net.hadess.PowerProfiles` integration.
- [x] **Weather & Lyrics Engines:** 30-minute cached Open-Meteo client with IP-API geolocation; six-provider raced synced lyrics engine (`dux-go/lyrics`) with local `.lrc` caching.

### 2.2 Bar Widget Containering & Chrome Architecture (`quickshell/Modules/Bar/`)
- [x] **End4 Grouping Chrome Model:** Centralized all slot background, hover tints, and corner seams into `MatusBarGroup.qml` and `MatusBarChrome.qml`.
- [x] **Widget Chrome Independence:** Bar widgets in `quickshell/Modules/Bar/Widgets/` hold NO chrome of their own; interactive primitives inherit `MatusBarPillWidget` or `MatusBarIconWidget`.
- [x] **Dynamic Layout & Group Styles:** Support for `"pills"`, `"segmented"` (ChromeOS-style fused seams), and `"none"` modes driven by `MatusConfig.bar.groupStyle`.
- [x] **Two-Part Popout Render Contract:** Decoupled interactive popout content (`z3` in `ShellOverlays.qml`) from connected background blur (`z1` in `ShellBackgrounds.qml` via `BarPopoutBackground.qml`).

### 2.3 Core Performance & Memory Optimization
- [x] **Typed Signal Routing:** `MatusDaemonService.qml` routes messages to domain-specific typed signals (`metricsReceived`, `cavaReceived`, `displayReceived`, `weatherReceived`, `powerReceived`, `recorderReceived`, etc.) and `messageReceived(type, data)`, eliminating generic broadcast fanout churn.
- [x] **FBO Shadow & Mask De-Trapping:** Replaced multi-layer `MultiEffect` mask pairs with single-FBO `Quickshell.Widgets.ClippingRectangle` and `MatusMaskedImage` across wallpaper carousels, lockscreen cards, and popouts.
- [x] **Gated Layer Textures:** `layer.enabled` bound strictly to active animation states (e.g. `layer.enabled: ripple.running`) across buttons and indicators.
- [x] **Timestamp Delta Timers:** `MatusStopwatchService` and `MatusTimerService` switched to wall-clock timestamp delta calculations, eliminating high-frequency polling when popouts are closed.
- [x] **On-Demand Dashboard Tabs:** Converted Dashboard sub-views (Weather, Clock, Notes) from bulk 200ms pre-warming to lazy, on-demand tab loading.
- [x] **Dux Shell Lifecycle & Native Loader Migration:** Replaced `MatusDestroyableLoader` with native `Loader` / `LazyLoader` across all 6 host files; centralized overlay lifecycle policy into `MatusOverlays` with 5-minute shared idle eviction timer; introduced `MatusServiceRef` with refcounted retain/release for idle service throttling (`MatusNightLightService`); enabled `reuseItems: true` on virtualized `ListView`s (`LauncherList`, `NetworkDetail`, `LyricsView`, `WallpaperView`, `WallpaperPicker`).

---

## 3. Open Work Packages (Pending / Future Implementation)

### 3.1 Work Package 1: Fragment Shader Conversions (`quickshell/Shaders/`)

#### 1.1 `frameMask` Single-Pass Fragment Shader
- **Current State:** `quickshell/Modules/UnifiedShell/ShellBackgrounds.qml` allocates a full-screen mask FBO on every monitor consumed by an inverted `MultiEffect` to cut the frame ring. The waterdrop notch re-renders the full-screen texture every frame during bar reveals.
- **Target:** Replace `frameFill` + `frameMask` with a single full-screen `ShaderEffect` (`quickshell/Shaders/frag/framering.frag`):
  - Uniforms: frame color, per-edge thickness (`vec4`), corner radius, notch width/height/active, mode gates.
  - SDF: Rounded-rect hole minus rounded notch rect with `fwidth` analytic anti-aliasing.
  - **Gain:** Reclaims two full-screen RGBA8 FBOs per monitor (~28MB at 1440p, ~66MB at 4K) and eliminates per-frame texture re-captures during bar reveals.

#### 1.2 `MatusConcavedRect` Internal SDF Conversion
- **Current State:** `quickshell/Components/Visual/MatusConcavedRect.qml` uses `ClippingRectangle` + `Repeater` of `RoundCorner` (`Shape { CurveRenderer }` path arcs) with 1px/2px bleed hacks to prevent anti-aliasing seams.
- **Target:** Maintain public API unchanged (`color`, `fillets` array, `connect*` flags); replace internals with a single `ShaderEffect` quad evaluating an SDF union of the main body and concave flare fillets.
  - **Gain:** Eliminates path re-tessellation per morph frame across `BarBackground`, `DrawerBackground`, `DockPreviewBackground`, and `BarPopoutBackground`; eliminates bleed hacks.

#### 1.3 `SdfMaskEffect` Reusable Popout Mask Wrapper
- **Target:** A lightweight reusable `layer.effect: ShaderEffect` for popout-scale masked cards (e.g. media player album art, clock cards), replacing `MultiEffect` and deleting invisible mask-source items.

---

### 3.2 Work Package 2: Backend Advanced Subsystem Upgrades (`backend/internal/`)

#### 2.1 Native Wayland Gamma Control (`zwlr_gamma_control_manager_v1`)
- **Current State:** `backend/internal/nightlight` supervises the external `hyprsunset` child process.
- **Target:** Generate pure Go Wayland client bindings for `wlr-gamma-control-unstable-v1.xml` in `backend/internal/proto/` via `go-wayland-scanner`.
  - Implement Planckian locus color temperature algorithm in Go to compute 16-bit RGB lookup tables (LUT).
  - Apply gamma LUTs directly via `ZwlrGammaControlV1.SetGamma`.
  - **Gain:** Completely removes `hyprsunset` runtime process dependency; enables smooth animated color temperature transitions with 0 subprocesses.

#### 2.2 Direct Kernel `evdev` Keyboard Lock Listener Fallback
- **Current State:** `backend/internal/keyboard` monitors sysfs `/sys/class/leds/input*::capslock/brightness`.
- **Target:** Add `/dev/input/event*` `evdev` reader with `EV_LED` event subscription as an alternative fallback for non-standard keyboard controllers.

---

### 3.3 Work Package 3: RAM & VRAM Refinements

#### 3.1 Daemon Metrics Idle Throttling
- **Current State:** `backend/internal/metrics/collector.go` runs an unconditional 2s ticker sampling CPU, GPU, memory, disk, and network, broadcasting to all connected clients.
- **Target:** Throttle metrics collection to 10s–30s or pause when the screen is locked/off or when no consumers (SystemMonitor) are active.

#### 3.2 `PixelClock` MultiEffect Mask Shader Migration
- **Current State:** `quickshell/Modules/Background/BackgroundWidgets/Clock/PixelClock.qml` uses 6 multi-effect FBO layers (`tileAFace`, `tileAPunch`, etc.) to punch overlapping Google Pixel display digits.
- **Target:** Migrate the punch effect to a small custom fragment shader or native `ClippingRectangle` layout, eliminating the 6 background FBO allocations.

#### 3.3 Delegate Virtualization for Heavy Lists
- **Current State:** `quickshell/Modules/Bar/Popout/ControlCenter/Details/BluetoothDetail.qml` and `AudioDeviceList.qml` use `Repeater` inside `Flickable`.
- **Target:** Convert dynamic device lists from `Repeater` to `ListView` with recycling delegates to bound memory when scanning large Bluetooth device environments.

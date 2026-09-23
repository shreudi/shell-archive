# Matushell Performance Optimization Blueprint & Execution Plan
`Keywords: performance, optimization, qml, quickshell, go, daemon, cava, metrics, memory, allocations, ipc, socket, latency, frame-budget, nvidia, thumbnails`

---

## ⚠️ CRITICAL DIRECTIVES FOR AI AGENTS (READ BEFORE IMPLEMENTING)

1. **THIS PLAN IS A LIVING STRATEGY — NEVER TRUST IT BLINDLY:**
   - Always verify the current state of the codebase before modifying any file. Code may have evolved since this document was written.
   - Do not apply changes by assumption. Trace the data flow end-to-end (QML UI → Service Singleton → Unix Socket → Go Daemon → Hardware/Kernel).
   - If a proposed optimization no longer applies, violates a design contract in `docs/architecture/`, or can be implemented more cleanly using standard library features (Ponytail principle), adapt accordingly.

2. **CROSS-REFERENCE WITH REFERENCE SHELLS FIRST:**
   - **Ambxst** (`~/.opensrc/repos/github.com/Axenide/Ambxst/main`): Primary reference for unified shell surfaces, bar/dock styling, popout render contracts, and QML services architecture.
   - **DankMaterialShell** (`~/.opensrc/repos/github.com/AvengeMedia/DankMaterialShell/master`): Reference for Go daemon backend architecture, native D-Bus integration, worker pools, and low-latency IPC.
   - **Zesis Shell** (`~/.opensrc/repos/github.com/zesis-shell/zesis/main`): Reference for zero-allocation stream parsing, 1D GPU shader textures, `wantsMinimalSize` surface downsizing, and stationary cursor filtering.
   - **Quickshell Upstream C++** (`~/.opensrc/repos/github.com/quickshell-mirror/quickshell`): Primary truth for Quickshell API signatures and behaviors.

3. **CORE PHILOSOPHY: MEASURABLE GAIN OVER THEORETICAL PERFECTION:**
   - Every phase in this document targets a specific, measurable bottleneck (QML thread frame time, heap allocation rate, subshell process forks, or CPU wakeups).
   - Do not add speculative abstractions, complex caching layers, or micro-optimizations that increase cognitive load without measurable gain.

---

## 1. Executive Summary & Problem Map

### 1.1 The Performance Bottlenecks
1. **QML UI Thread Overload (8ms Budget):**
   - Single-threaded JS event loop was receiving high-frequency broadcast events (CAVA at 60 FPS, system metrics at 1–2 Hz) multiplexed across **15+ service singletons** via a single generic `messageReceived` signal.
   - Dead array allocations (`pushHistory` running `.slice()`, `.push()`, `.shift()` on 8 unused 60-sample history arrays every second) thrashing the V4 JS garbage collector.
   - Massive static datasets (3,500+ items in `EmojiView.qml`) bound directly to ListView models without view slicing.
2. **Backend Daemon CPU & Fork Waste:**
   - Continuous `nvidia-smi` CLI executions every 1–2s in `metrics/gpu.go` burning 50–150ms of CPU per sample and preventing dGPU PCIe sleep (`d3cold`).
   - Dynamic slice allocation and JSON string allocations inside `cava.go` on every 60 FPS audio frame.
   - Subprocess `magick` CLI forks in `ThumbnailPool` instead of in-process Go image decoding.
   - Redundant network fetches on socket reconnect in `MatusWeatherService.qml`.
3. **Compositor & Layer-Shell Surface Footprint:**
   - Inactive edge reservation windows (`exclusiveZone: -1`) and empty background widget windows remaining mapped across multi-monitor setups.

---

## 2. Phase-by-Phase Execution Plan

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│                             OPTIMIZATION ROADMAP                                 │
├──────────────────────────┬───────────────────────────────────────────────────────┤
│ Phase 1: Frontend Fast-  │ • Typed signal routing on MatusDaemonService          │
│          Path & Pruning  │ • Prune dead history arrays & pushHistory mutations   │
├──────────────────────────┼───────────────────────────────────────────────────────┤
│ Phase 2: Hot-Path Go     │ • Pre-allocated scratch buffers in CAVA 60 FPS loop   │
│          Zero-Alloc      │ • Change-gated CAVA frame broadcasting (>0.002 delta) │
│                          │ • In-place /proc parsing (zero heap string splits)    │
├──────────────────────────┼───────────────────────────────────────────────────────┤
│ Phase 3: Hardware & Heavy│ • Gate nvidia-smi & prioritize sysfs/hwmon temps      │
│          De-Stalling     │ • In-process Go wallpaper thumbnail generator (image) │
│                          │ • Eliminate redundant weather socket re-fetch         │
├──────────────────────────┼───────────────────────────────────────────────────────┤
│ Phase 4: UI & Surfaces   │ • Slice EmojiView initial dataset to maxResults (50)  │
│          Reclamation     │ • Unmap reservation & background windows when empty   │
├──────────────────────────┼───────────────────────────────────────────────────────┤
│ Phase 5: Clipboard       │ • Delegate cliphist list/decode/delete to Go daemon   │
│          Delegation      │ • Remove shell pipes & awk invocations from QML       │
└──────────────────────────┴───────────────────────────────────────────────────────┘
```

---

### Phase 1: Frontend Fast-Path & Signal Routing

#### 1.1 Objective
Eliminate broadcast multiplexing on the QML thread and remove unused history memory churn.

#### 1.2 Files to Modify
- `Services/MatusDaemonService.qml`
- `Services/MatusCavaService.qml`
- `Services/MatusResourceService.qml`
- `Services/MatusGpuService.qml`
- `Services/MatusNetworkUsageService.qml`
- `Services/MatusWeatherService.qml`
- `Services/MatusDisplayService.qml`
- `Services/MatusNightLightService.qml`
- `Services/MatusPowerProfileService.qml`
- `Services/MatusRecorderService.qml`

#### 1.3 Implementation Details
1. **Typed Signal Routing in `MatusDaemonService.qml`:**
   Add dedicated signals for high-frequency or domain-specific messages so services only wake when their own data arrives:
   ```qml
   // Signal declarations
   signal cavaReceived(var data)
   signal metricsReceived(var data)
   signal displayReceived(var data)
   signal weatherReceived(var data)
   signal powerReceived(var data)
   signal nightlightReceived(var data)
   signal recorderReceived(var data)
   signal keyboardLocksReceived(var data)
   signal messageReceived(string type, var data) // Fallback for rare/dynamic actions

   // In SplitParser onRead:
   var msg = JSON.parse(trimmed);
   if (!msg || !msg.type) return;

   switch (msg.type) {
       case "cava": root.cavaReceived(msg.data); break;
       case "metrics": root.metricsReceived(msg.data); break;
       case "display": root.displayReceived(msg.data); break;
       case "weather": root.weatherReceived(msg.data); break;
       case "power": root.powerReceived(msg.data); break;
       case "nightlight": root.nightlightReceived(msg.data); break;
       case "recorder": root.recorderReceived(msg.data); break;
       case "keyboard_locks": root.keyboardLocksReceived(msg.data); break;
       default: root.messageReceived(msg.type, msg.data); break;
   }
   ```
2. **Update Service Listeners:**
   In `MatusCavaService.qml`, replace `onMessageReceived` with `onCavaReceived(data)`. In `MatusResourceService.qml`, replace with `onMetricsReceived(data)`.
3. **Prune Dead History Ring Buffers:**
   Remove `cpuHistory`, `memHistory`, `tempHistory`, `diskHistory`, `gpuUsageHistory`, `gpuTempHistory`, `downHistory`, `upHistory`, and their respective `pushHistory` helper functions from `MatusResourceService.qml`, `MatusGpuService.qml`, and `MatusNetworkUsageService.qml`.

#### 1.4 Verification
- Run `./scripts/dev/check.sh` to ensure QML format and conventions pass.
- Verify bar resource rings and liquid popouts continue updating seamlessly.

---

### Phase 2: Hot-Path Go Daemon Zero-Allocation Streamers

#### 2.1 Objective
Eliminate GC pressure and memory thrashing in high-frequency background loops (CAVA audio frames and kernel metrics sampling).

#### 2.2 Files to Modify
- `backend/internal/cava/cava.go`
- `backend/internal/metrics/cpu.go`
- `backend/internal/metrics/memory.go`
- `backend/internal/metrics/network.go`

#### 2.3 Implementation Details
1. **Pre-allocated CAVA Scratch Slices & Change Gating (`backend/internal/cava/cava.go`):**
   - Pre-allocate `rawScratch []float64` and `nextScratch []float64` in `cava.Service` (capped at 128 bars).
   - In `processFrame(line string)`: parse ASCII numbers directly into `s.rawScratch` without dynamic `append()` re-allocations.
   - Add change-gated silence suppression (Zesis pattern):
     ```go
     func framesEqual(a, b []float64, threshold float64) bool {
         if len(a) != len(b) { return false }
         for i := range a {
             if math.Abs(a[i]-b[i]) > threshold { return false }
         }
         return true
     }
     ```
   - If frame delta across all bars is `<= 0.002` during active playback, skip socket write to avoid waking QML.
2. **In-Place Buffer Parsing for `/proc/stat` & `/proc/meminfo`:**
   - In `cpu.go` and `memory.go`, read using a reusable byte buffer rather than `scanner.Text()` and `strings.Fields()`.
   - Parse ASCII integers by scanning digits directly from byte slices to eliminate transient string allocations.

#### 2.4 Verification
- Run `make -C backend test` and `make -C backend vet`.
- Monitor Go daemon RSS memory over 15 minutes of audio playback (`ps -o rss,vsz,comm -p $(pgrep matus)`); RSS should stay stable at <25MB.

---

### Phase 3: Hardware & Heavy Operations De-Stalling

#### 3.1 Objective
Stop CPU spikes from external CLI tools (`nvidia-smi`, `magick`) and prevent hybrid GPU power wakeups.

#### 3.2 Files to Modify
- `backend/internal/metrics/gpu.go`
- `backend/internal/matugen/thumbnails.go`
- `Services/MatusWeatherService.qml`

#### 3.3 Implementation Details
1. **Nvidia GPU Polling Mitigation (`backend/internal/metrics/gpu.go`):**
   - Probe `/sys/class/hwmon/` for Nvidia temperature sensors during `probe()`.
   - When sampling temperature, read hwmon directly (0ms, zero forks).
   - For `nvidia-smi` utilization queries:
     - Only sample when `SystemMonitor` popout is actively open or when utilization is explicitly requested.
     - When idling (bar only), default to hwmon temperature and cached/zero utilization to allow Nvidia dGPU to enter PCIe `d3cold` low-power sleep.
2. **In-Process Go Image Thumbnailing (`backend/internal/matugen/thumbnails.go`):**
   - Replace `exec.Command("magick", ...)` with standard library `image/jpeg` / `image/png` decoders and `golang.org/x/image/draw.BiLinear.Scale`.
   - Generates thumbnails in memory in ~2ms per image (compared to ~40–60ms per `magick` process spawn) with zero external process overhead.
3. **Eliminate Duplicate Weather Fetch on Connect (`Services/MatusWeatherService.qml`):**
   - In `onIsConnectedChanged`:
     ```qml
     // WRONG: Triggers immediate forced network request on every reconnect
     MatusDaemonService.send("get_weather");
     root.fetchWeather();

     // CORRECT: Request cached data from daemon; let daemon handle refresh timers
     MatusDaemonService.send("get_weather");
     ```

#### 3.4 Verification
- Run `make -C backend test`.
- Load a wallpaper directory with 50+ images in the Hub/Launcher and check CPU utilization during thumbnail generation.

---

### Phase 4: UI & Surface Resource Reclamation

#### 4.1 Objective
Prevent QML list model freezes and unmap unnecessary Wayland layer-shell surfaces.

#### 4.2 Files to Modify
- `Modules/Drawers/Widgets/Launcher/Views/EmojiView.qml`
- `Modules/UnifiedShell/ReservationWindows.qml`
- `Modules/Background/BackgroundWidgets/BackgroundWidgets.qml`

#### 4.3 Implementation Details
1. **Emoji View Initial Slicing (`EmojiView.qml`):**
   - When `filterText.length === 0`, do NOT pass the raw 3,500-item array:
     ```qml
     function updateFilteredEmojis() {
         const query = filterText.toLowerCase().trim();
         if (query.length === 0) {
             filteredEmojis = EmojiDB.data.slice(0, root.maxResults); // Cap to 50
         } else {
             // ... search loop ...
         }
     }
     ```
2. **Reservation Window Mapping Gate (`ReservationWindows.qml`):**
   - Gate `visible` so empty reservation windows (where `exclusiveZone <= 0`) are not mapped to the compositor:
     ```qml
     PanelWindow {
         screen: screenScope.screen
         visible: MatusOverlays.shellReady && !screenScope.fullscreenDisabled && exclusiveZone > 0
         // ...
     }
     ```
3. **Background Widgets Monitor Gate (`BackgroundWidgets.qml`):**
   - If a monitor is non-primary and no widgets or visualisers are enabled on secondary screens, set `visible: false` on `canvasWindow` to release the full-screen transparent layer surface.

#### 4.4 Verification
- Open the Launcher, switch to Emoji view (`>emoji`), and verify zero frame drop on initial presentation.
- Run `hyprctl layers` to confirm only active reservation windows are registered.

---

### Phase 5: Clipboard Pipeline Daemon Delegation

#### 5.1 Objective
Offload `cliphist` enumeration, image decoding, and entry deletion from QML subshells to the Go daemon.

#### 5.2 Files to Modify
- `backend/internal/clipboard/clipboard.go`
- `backend/internal/clipboard/types.go`
- `Modules/Drawers/Widgets/Launcher/Views/ClipboardView.qml`

#### 5.3 Implementation Details
1. **Backend Clipboard Engine (`backend/internal/clipboard/`):**
   - Add handlers for `get_clipboard_history`, `delete_clipboard_entry`, `wipe_clipboard`, and `decode_clipboard_image`.
   - Run `cliphist list` in Go, parse tabs/types, and return structured JSON models over `/tmp/matus.sock`.
   - Decode images asynchronously in worker goroutines with an in-memory or filesystem cache.
2. **QML Clipboard View Refactor (`ClipboardView.qml`):**
   - Replace `Process { id: fetchProc; command: ["cliphist", "list"] }` with `MatusDaemonService.send("get_clipboard_history")`.
   - Bind results directly to `root.entries` without running shell pipelines (`awk`, `sh -c`).

#### 5.4 Verification
- Run `make -C backend test` and `./scripts/dev/check.sh`.
- Test copying text and images, navigating history, and deleting items via `ClipboardView`.

---

## 3. Measurable Success Metrics

| Metric | Pre-Optimization Baseline | Target Post-Optimization | Verification Method |
| :--- | :--- | :--- | :--- |
| **QML Idle Frame Budget** | 2–5ms jitter spikes | **< 0.5ms steady** | `QS_LOG_FRAME_TIME=1` / Perf inspector |
| **60 FPS Cava JS Wakeups** | 900+ dispatches/sec | **60 dispatches/sec** (targeted only) | QML profiler / Signal trace |
| **Nvidia Idle dGPU State** | Kept awake (`d0` active) | **`d3cold` (PCIe low-power)** | `cat /sys/bus/pci/devices/.../power_state` |
| **Wallpaper Thumbnail Batch** | 50 subprocess forks (~2.5s) | **0 forks (~100ms in Go)** | Time to populate 50 thumbnails |
| **Emoji View Open Delay** | ~80–120ms UI stutter | **< 4ms (instant)** | Launcher view switch benchmark |
| **Go Daemon Resident Memory** | ~18 MB | **< 20 MB** (zero GC growth) | `ps -o rss -p $(pgrep matus)` |

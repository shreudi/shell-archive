# Matushell RAM & VRAM Optimization Blueprint & Execution Plan
`Keywords: memory, ram, vram, fbo, layers, textures, sourcesize, loaders, retainOnClose, eviction, gc, virtualization, timers, dankmaterialshell, zesis`

---

## ⚠️ CRITICAL DIRECTIVES FOR AI AGENTS (READ BEFORE IMPLEMENTING)

1. **THIS PLAN IS A DESIGN BLUEPRINT — NEVER TRUST IT BLINDLY:**
   - Always verify the current state of the codebase before modifying any file. Code and component structures may have changed.
   - Do not apply changes by assumption. Trace the actual QML component tree, loader lifecycles, signal routes, and memory bindings end-to-end.
   - If an optimization no longer applies, causes visual regressions, breaks animation choreography, or violates contracts in `docs/architecture/`, adapt the solution or ask the operator.

2. **CROSS-REFERENCE WITH REFERENCE SHELLS FIRST:**
   - **DankMaterialShell** (`~/.opensrc/repos/github.com/AvengeMedia/DankMaterialShell/master`):
     - Check `quickshell/Services/PopoutService.qml` & `quickshell/Widgets/DankPopoutHost.qml` for popout warmth, `_pendingUnloads`, and session/idle eviction.
     - Check `quickshell/Modals/Common/DankModalHost.qml` for modal content destruction (`keepContentLoaded: false`).
     - Check `quickshell/Common/WorkspaceModel.js` for model object pooling and stable identity caching.
   - **Zesis Shell** (`~/.opensrc/repos/github.com/zesis-shell/zesis/main`):
     - Check `docs/qml-patterns.md`, `CavaVisualizer.qml`, and `DesktopWidget.qml` for 1×1 surface downsizing (`wantsMinimalSize`), procedural 1D GPU textures, and zero-allocation parsing.
   - **Quickshell Upstream C++** (`~/.opensrc/repos/github.com/quickshell-mirror/quickshell/master`):
     - Primary source of truth for `LazyLoader`, `QQmlIncubator`, `FileView`, `Process`, and Wayland layer shell surface lifecycle.

3. **CORE PRINCIPLES (PONYTAIL + READABILITY):**
   - **Shortest working diff wins**: Do not create complex manager classes, abstraction layers, or speculative pooling frameworks when native QML properties (`active: false`, `sourceSize`, `cache: false`, `ListView`) solve the issue.
   - **Never call `gc()` in hot paths**: `gc()` causes a blocking stop-the-world pause in the single-threaded QML engine. Only trigger `gc()` on macro lifecycle transitions (screen sleep, session lock, modal hub destruction).
   - **Preserve code readability**: Maintain standard section headers (`// --- Public API ---`, `// --- Local State ---`) and run `./scripts/dev/fix.sh` and `./scripts/dev/check.sh` after edits.

---

## 1. Executive Summary & Problem Map

### 1.1 Memory Hotspots in Matushell Today
1. **Persistent QML Scene Graphs (`retainOnClose: true` in `ShellOverlays.qml`):**
   - Five heavy popouts (`ControlCenter`, `NotificationPanel`, `PowerProfile`, `MediaPlayer`, `SystemMonitor`) set `retainOnClose: true`. Once toggled, all child items, sub-views, image providers, and bindings stay pinned in RAM indefinitely until system sleep.
2. **GPU VRAM & Offscreen Framebuffers (`layer.enabled: true` in `PixelClock.qml`):**
   - `PixelClock.qml` allocates **6 full-screen/full-stage FBO textures** (`tileAFace`, `tileAPunch`, `tileBFace`, `tileBPunch`, `tileCFace`, `tileCPunch`) permanently for glyph punching via `MultiEffect`. On 1440p / 4K displays, this consumes tens to hundreds of megabytes of VRAM.
3. **Unbounded Image Decodes & Texture Cache Leaks:**
   - Dynamic/transient images (album art, screen snip thumbnails, clipboard previews) lack explicit `sourceSize` constraints, decoding at native resolutions into 32-bit RGBA buffers. By default, Qt retains them in its global texture cache (`cache: true`).
4. **List Construction Over-Allocation (`Repeater` vs `ListView`):**
   - `ClipboardView.qml`, `NetworkDetail.qml`, and `BluetoothDetail.qml` instantiate full QML item trees for every scanned item using `Repeater`, rather than virtualizing delegates.
5. **Per-Item Timer Churn:**
   - `NotifData.qml` spawns a dedicated 100ms `Timer` per active notification popup, adding multiple concurrent event loop wakeups.

---

## 2. Phase-by-Phase Execution Plan

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                               RAM OPTIMIZATION ROADMAP                                 │
├──────────────────────────┬─────────────────────────────────────────────────────────────┤
│ Phase 1: Popout Tiered   │ • Selective retainOnClose (CC warm, others ephemeral)       │
│          Eviction & GC   │ • 5-minute inactivity eviction timer for warm popouts       │
│                          │ • Screen sleep & Lockscreen macro flush + single-shot gc()  │
├──────────────────────────┼─────────────────────────────────────────────────────────────┤
│ Phase 2: GPU VRAM & FBO  │ • Migrate PixelClock 6-layer MultiEffect to GLSL shader    │
│          Reduction       │ • Audit layer.enabled across modules & components           │
├──────────────────────────┼─────────────────────────────────────────────────────────────┤
│ Phase 3: Texture Bounding│ • Standardize sourceSize on all Image components            │
│          & Cache Policy  │ • Set cache: false on dynamic/transient image paths         │
├──────────────────────────┼─────────────────────────────────────────────────────────────┤
│ Phase 4: Virtualization  │ • Virtualize ClipboardView, NetworkDetail, BluetoothDetail  │
│          & Timer Merging │ • Centralize NotifData 100ms timers into MatusNotifService │
├──────────────────────────┼─────────────────────────────────────────────────────────────┤
│ Phase 5: Anchor Deferral │ • Defer non-critical services in MatusStartService          │
│          & Perf Docs     │ • Codify memory regression guards in docs/performance.md    │
└──────────────────────────┴─────────────────────────────────────────────────────────────┘
```

---

### Phase 1: Popout Lifecycle & Tiered Inactivity Eviction

#### Objective
Prevent closed popouts from indefinitely pinning megabytes of heap memory while preserving instant open responsiveness for frequently accessed panels (Control Center).

#### Reference Pattern (DankMaterialShell)
In DMS (`quickshell/Services/PopoutService.qml`), popouts are warm during active use, but hook into `SessionService.onSessionLocked` and `IdleService.onMonitorsOff` to run `_flushPendingUnloads()` and free scene graphs when the user is away.

#### Implementation Tasks
1. **Configure Selective Popout Retention (`Modules/UnifiedShell/ShellOverlays.qml`):**
   - Keep `ControlCenter` warm: `retainOnClose: true`.
   - Switch secondary, rarely opened popouts (`MediaPlayer`, `PowerProfile`, `SystemMonitor`) to destroy-on-close: `retainOnClose: false`.
2. **Add Inactivity Eviction Timer to Warm Loaders:**
   - In `ShellOverlays.qml` (or inside `MatusDestroyableLoader.qml`), add an inactivity timer (e.g. 5 minutes). If a warm panel remains closed for 5 minutes, call its `flush()` method to unload the QML AST.
3. **Macro Lifecycle Eviction + One-Shot GC:**
   - In `ShellOverlays.qml`, connect to `MatusIdleService.idle` / `Idle.monitorsOff` and `MatusState.lockscreenVisible` (or `WlSessionLock`).
   - On display sleep or lock, invoke `flushWarmLoaders()` across all warm popouts, followed by `gc()` to immediately collect detached DOM objects and wrappers.

```qml
// Example Pattern in ShellOverlays.qml
Timer {
    id: ccInactivityTimer
    interval: 300000 // 5 minutes
    repeat: false
    onTriggered: {
        if (!controlCenterLoader.active && controlCenterLoader.isLoaded) {
            controlCenterLoader.flush();
        }
    }
}

Connections {
    target: MatusIdleService
    function onMonitorsOffChanged() {
        if (MatusIdleService.monitorsOff) {
            root.flushWarmLoaders();
            gc();
        }
    }
}
```

---

### Phase 2: GPU VRAM & Multi-Layer FBO Reduction (`PixelClock.qml`)

#### Objective
Eliminate redundant offscreen Framebuffer Object (FBO) textures in background visual elements.

#### Reference Pattern (Zesis & CavaVisualizer)
Zesis uses procedural fragment shaders (`.frag.qsb`) or downscales offscreen stages to the exact bounding box instead of allocating full-screen multi-layer textures.

#### Implementation Tasks
1. **Analyze `PixelClock.qml` MultiEffect Layers:**
   - Inspect lines 86–230 of `Modules/Background/BackgroundWidgets/Clock/PixelClock.qml`.
   - Currently, `tileAFace`, `tileAPunch`, `tileBFace`, `tileBPunch`, `tileCFace`, `tileCPunch` allocate 6 separate `layer.enabled: true` offscreen textures.
2. **Procedural Shader Conversion:**
   - Replace the multi-pass `MultiEffect` punch mask with a single GLSL fragment shader (`pixel_clock.frag` compiled to `pixel_clock.frag.qsb` via `scripts/internal/compile-shaders.sh`), or clamp `sourceSize` / stage geometry to local tile dimensions rather than parent canvas dimensions.
3. **Audit `layer.enabled` across Modules:**
   - Grep `layer.enabled: true` across `Modules/` and `Components/`.
   - Ensure all layers are conditionally enabled only during active animations (`layer.enabled: anim.running`) or visibility (`layer.enabled: visible`).

---

### Phase 3: Universal Image Bounding & Texture Cache Controls

#### Objective
Prevent unconstrained bitmap decoding in RAM/VRAM and eliminate leaks in QtQuick's global texture cache.

#### Implementation Tasks
1. **Enforce `sourceSize` Bounding on All `Image` Elements:**
   - Audit all `Image` usages across `Modules/` (`WallpaperPicker`, `ClipboardView`, `MediaPlayer`, `NotificationPanel`, `Dock`, `Launcher`).
   - Guarantee every `Image` defines `sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))` or explicit token sizing (e.g. `Theming.iconSizeXl`).
2. **Disable Texture Caching on Dynamic/Transient Assets:**
   - For images whose source URLs change frequently or are ephemeral:
     - Media player album art: `cache: false`
     - Screen snip thumbnail previews: `cache: false`
     - Clipboard decoded images: `cache: false`
     - Wallpapers loaded dynamically: `cache: false`
3. **Verify `asynchronous: true` on Image Decodes:**
   - Ensure disk and remote image decodes run off the GUI thread using `asynchronous: true`.

---

### Phase 4: QML List Virtualization & High-Frequency Timer Centralization

#### Objective
Eliminate bulk item tree allocation for scanned/history datasets and consolidate high-frequency timers in the QML event loop.

#### Implementation Tasks
1. **Virtualize Lists with `ListView`:**
   - **`ClipboardView.qml`**: Replace `Repeater` inside `Column` with virtualized `ListView`. Set `clip: true` and reuse delegates.
   - **`NetworkDetail.qml` & `BluetoothDetail.qml`**: Replace `Repeater` scanning rows with `ListView` or slice visible scanned arrays (e.g. `.slice(0, 20)`).
2. **Centralize Notification Countdown Timers:**
   - In `Services/NotifData.qml` (lines 182–195), remove the per-notification `Timer { interval: 100 }`.
   - In `Services/MatusNotificationService.qml`, maintain a single shared 100ms `Timer` that iterates over active notification instances and decrements their remaining time in a single pass. Stop the timer when no active popups exist.

---

### Phase 5: Startup Singleton Anchor Optimization & Performance Rules

#### Objective
Defer non-critical services until requested and establish strict regression guards in documentation.

#### Implementation Tasks
1. **Refine Boot Anchors (`Services/MatusStartService.qml`):**
   - Keep critical background and D-Bus listeners anchored (`Daemon`, `Audio`, `Resources`, `Network`, `Bluetooth`).
   - Remove on-demand singletons from `MatusStartService.qml` (`MatusRecorderService`, `MatusFaceService`, `MatusGamemodeService`), allowing them to instantiate lazily when their respective UI features are first invoked.
2. **Codify Regression Rules in `docs/constraints/performance.md`:**
   - Document rules for `sourceSize`, `cache: false`, `retainOnClose`, list virtualization, and macro-only `gc()` usage.

---

## 3. Verification & Validation Checklist

Before marking any phase complete, the implementing agent must run and verify:

1. **Syntax & Convention Checks:**
   ```bash
   ./scripts/dev/check.sh
   # If formatting fixes are needed:
   ./scripts/dev/fix.sh
   ```
2. **Memory Footprint Inspection:**
   - Check process RSS and private dirty memory before and after opening/closing popouts:
     ```bash
     ps -o pid,rss,cmd -C quickshell
     smem -P quickshell -k
     ```
   - Verify that closing popouts and triggering sleep flush reclaims memory.
3. **Visual & Interaction Verification:**
   - Confirm `ControlCenter` opens instantly on repeat toggles.
   - Confirm `MediaPlayer`, `PowerProfile`, and `SystemMonitor` load cleanly without visual stutter.
   - Confirm `PixelClock` text rendering and glyph shapes match visual design specifications.
   - Confirm notification popups count down smoothly and dismiss accurately.
   - Confirm clipboard history and Wi-Fi lists scroll smoothly with virtualized delegates.

# Performance Constraints & Guidelines

<!--
Agent Navigation Card:
- Domain: Strict 8ms Frame Budget, GPU Layer/FBO Rules, Process Spawns, and Memory Bounds
- Key Constraints: 8ms frame budget, single-FBO `ClippingRectangle`, timer throttling, retain/release lifecycle
- Related Docs: .agents/docs/constraints/gotchas.md, .agents/docs/architecture/system-services.md, .agents/docs/ui/advanced-masking.md
- Relevant Skills: code-review, design-standard, backend-dev
-->

| Domain | Sections |
| :--- | :--- |
| **GPU / Rendering** | §1, §2, §11, §14, §16 |
| **Services / I/O / Timers** | §3, §4, §5, §6, §13 |
| **UI / Lifecycle / RAM** | §7, §8, §9, §10, §12, §15 |

The QML event loop is single-threaded. Any operation taking longer than **8ms** drops frames, causing visual jank. Follow these strict performance limits.

---

## 1. GPU Offscreen Buffering (`layer.enabled`)

Setting `layer.enabled: true` allocates an offscreen GPU texture.
*   **Rule (Animations):** Only enable layers during spatial transforms (scale/opacity animations): `layer.enabled: panelAnim._animating`.
*   **Rule (Static / Simple Items):** Never use `layer.enabled` on solid rectangles, scrims, or simple container items.
*   **Rule (Resizing Items):** Never use layers on components whose size is animating (e.g., detail expansion, list filtering). The GPU texture is re-allocated every frame as size changes, causing frame drops and visual artifacts.
*   **Rule (No Nested FBOs in 60fps Animating Containers):** Never nest `layer.enabled: true` or `MultiEffect` blur inside a continuously animating container (`RotationAnimation`, `FrameAnimation` — e.g., `CookieClock` glass/blur). Every animation frame dirties the parent transform and forces all nested FBOs and blur passes to re-render at 60fps.
*   **Exception (Unified Shell Translucent Group & Self-Masking Panels):** `ShellBackgrounds` no longer uses a fullscreen `MultiEffect` shadow wrapper — `BlobField` computes drop shadows analytically in-shader and floating sibling cards use zero-FBO `RectangularShadow`. `shellBackground` only enables `layer.enabled: Theming.shellSurfaceOpacity < 0.999` for group-opacity flattening when translucent (allocating 0 FBOs at default opaque `1.0`). Panels following the [`ShaderEffectSource` self-masking architecture](../ui/advanced-masking.md) may also keep `layer.enabled: true` while active because the flattened FBO *is* the mask texture. Guard shape-feed updates so `BlobField` does not trigger redundant redraws when geometry is unchanged.

---

## 2. Masking & Clipping (`ClippingRectangle` vs `MultiEffect`)

Offscreen `MultiEffect` mask pairs allocate two FBO textures per delegate, reallocating every frame if the item dimensions animate.
*   **Preferred (Single-FBO Rounded Clipping):** For clipping children, images, or progress fills to a corner radius, use `Quickshell.Widgets.ClippingRectangle` or `MatusMaskedImage`. Internally they render children through a hidden `ShaderEffectSource` + clip-rect `ShaderEffect` — one content FBO per instance instead of the two-plus-mask of a `MultiEffect` mask pair, with no mask-threshold pass. Still reallocate on resize: prefer static-size content (see gotcha §25):
```qml
import Quickshell.Widgets

ClippingRectangle {
    anchors.fill: parent
    radius: root.radius
    color: "transparent"

    // ... clipped child content / images / progress fills
}
```
*   **Preferred (Zero-FBO Rounded-Rect Shadows — `RectangularShadow`):** For drop shadows on standalone rounded rectangles or resizing cards (e.g., floating bar/popout/sidebar/drawer cards, overview thumbnails, edit-mode cards), use `QtQuick.Effects.RectangularShadow` (`z: -1`, `anchors.fill: parent`) instead of `layer.enabled` + `MultiEffect`. `RectangularShadow` renders analytically with **zero FBO**, never reallocates textures during resize animations, and never clips at the `Rectangle`'s `width × height` bounds (attaching `layer.effect: MultiEffect` directly to a `Rectangle` clips the shadow to the item's own bounds).
*   **Rule (MultiEffect Restriction):** Restrict `MultiEffect` strictly to use cases requiring shader post-processing on non-rectangular or composite silhouettes (e.g., blur, inverted cutouts, or shared shadows on fixed-size padded hosts like `IslandBackground`). Never allocate `layer.enabled` + `MultiEffect` solely to clip an image or rectangle to rounded corners, or to cast a shadow on a resizing `Rectangle`.
*   **Rule (Gating `layer.enabled` to Active States):** Effects and masks (e.g. `MediaShapeButton`, `PlayPauseButton`, `ClippingMaterialShape`, `LiquidShape`, `IslandBackground` shadows) must bind `layer.enabled` strictly to `visible` or active animation states, remaining `false` while hidden or idle to release GPU offscreen textures.
*   **Rule (Gating Scroll-Fade Layers & Internal Masks):** Scrollable fade wrappers (`MatusFadeFlickable`, `MatusFadeEffect`) must gate both the host `layer.enabled` and any internal mask item's `layer.enabled` on `visible && (contentHeight > height || contentWidth > width)` (matching orientation) so non-overflowing or hidden views allocate zero offscreen FBOs.
*   **Rule (Explicitly Gate `ShaderEffectSource.live`):** `ShaderEffectSource.live` defaults to `true` in QtQuick. Always bind `live: visible` (or `live: false` for static captures) so hidden or idle components do not continuously re-capture FBOs on child updates.

---

## 3. Process Spawns (`fork+exec`)

Every process spawn blocks the main thread.
*   **Rule (Timer Convergence):** Do not run multiple polling timers at similar intervals. They periodically fire on the same frame, causing compound CPU stalls. Stagger intervals or merge polling into a single timer.
*   **Rule (DDC / APPLE Display):** Never poll `ddcutil` or `asdbctl` on a timer. I2C reads take 10-100ms. Read **once at startup**, use optimistic local state, and write asynchronously via `Quickshell.execDetached()`.
*   **Rule (Shared Processes):** When using `Variants` to create per-screen windows, define the `Process` and `Timer` outside the delegate in a shared `Scope` so they do not duplicate per monitor.

---

## 4. Native APIs vs. Command Polling

Use reactive APIs instead of spawning shell tools on intervals:

| System Target | Native / Daemon API (Preferred) | Command / Polling (Prohibited) |
|---|---|---|
| **Audio State** | `Quickshell.Services.Pipewire` | Polling `wpctl` / `wireplumber` |
| **Battery State** | `Quickshell.Services.UPower` | Reading `/sys/class/power_supply` |
| **Clock / Time** | `Quickshell.SystemClock` | Running `date` / `new Date()` + Timer |
| **Idle Monitor** | `Quickshell.Wayland.IdleMonitor` | Polling idle timers |
| **Backlight** | Go Daemon Socket (`logind` D-Bus / sysfs) | Spawning `brightnessctl` subprocesses |
| **Hyprland `eval` / `reload` / `getoption`** | Go Daemon Direct `.socket.sock` (`MatusDaemonService.send("hypr_eval" / "hypr_reload" / "hypr_getoption", ...)`, `backend/internal/hyprland`) | Spawning `hyprctl` / `hypreval` subprocesses |
| **Clipboard Text** | Native `Quickshell.clipboardText` | Spawning `wl-copy` subprocesses |
| **Timezone Offsets & Catalog** | In-process `Intl.DateTimeFormat(..., { timeZoneName: "shortOffset" })` + lazy `FileView` on `/usr/share/zoneinfo/zone1970.tab` | Spawning `timedatectl` or `bash`+`date` loops |

---

## 5. File I/O & JSON Parsing

*   **Rule (watchChanges):** Use `FileView` with `watchChanges: true` for in-place files (e.g., `/proc/meminfo`). Do not call `cat` via `Process`.
*   **Rule (JSON.parse):** Never place `JSON.parse` inside a property binding (re-evaluates on every change). Parse inside `onLoaded` signal handlers and store the result in a writable `property var`.
*   **Rule (Adapter Write Bursts):** Never call `writeAdapter()` directly per change from `onAdapterUpdated`. Every `JsonObject` property NOTIFY re-serializes the whole adapter on the UI thread, and `FileView` has no write queue — starting a new write first blocks the UI thread cancelling the in-flight one (`fileview.cpp` `cancelAsync` → `waitForJob()`, "This really shouldn't block but it isn't worth fixing for now"). `MatusConfig` coalesces bursts (slider drags, bulk style writes) through a 100ms `writeDebounceTimer` so one burst costs one serialize + one write.

---

## 6. Large Datasets & In-Memory Filtering

### 6.1 Array Assignment Freeze (`list<var>` vs `var`)
*   **Pattern:** Pre-compile massive static JSON datasets (like the 3,500+ emoji database) into JavaScript files marked with `.pragma library`. This parses them exactly once at startup.
*   **Rule:** Never assign a large JavaScript array (whether from a `.pragma library` or dynamically parsed from a daemon socket payload like `cliphist`) into a strictly-typed `list<var>` property. QML will deeply iterate and wrap every single item inside a QML wrapper on assignment, freezing the UI. Always use a generic `property var` reference instead:
```qml
// WRONG: O(N) deep QML wrapping, freezes engine
property list<var> entries: []
entries = parsedLargeArray

// CORRECT: O(1) JavaScript pointer assignment, zero lag
property var entries: []
entries = parsedLargeArray
```

### 6.2 Filtering Optimizations
Filtering large lists (like search queries) on every keystroke blocks the QML thread. Combine these two patterns:
1.  **Early Bailout Loop:** Avoid standard `Array.prototype.filter()`. Use a `for` loop that breaks once the result count reaches a visible threshold (e.g., 50 items):
    ```qml
    function updateFilteredEmojis() {
        var query = filterText.toLowerCase().trim()
        var results = []
        var source = EmojiDB.data
        for (var i = 0; i < source.length; i++) {
            if (source[i].s.indexOf(query) !== -1) {
                results.push(source[i])
                if (results.length >= 50) break
            }
        }
        filteredEmojis = results
    }
    ```
2.  **Debounce Keystrokes:** Run the filtering logic inside a debounced `Timer` (e.g., 60ms) to prevent executing queries for intermediate keystrokes during rapid typing. Stop the debounce timer inside programmatic `refresh()` paths so mode switches or resets do not trigger a redundant second filter pass 60ms later.
3.  **Pre-Indexed Search Blobs & Icon Resolution:** Precompute lowercased search blobs (`searchBlob`) and static icon URLs (`Quickshell.iconPath`) once when building the source index rather than calling `.toLowerCase()`, `.join()`, or `Quickshell.iconPath()` per entry on every keystroke or delegate bind.

---

## 7. Model Updates & Counters

*   **Rule (Incremental Model Updates):** For `ListView` models, use a QML `ListModel` or Quickshell `ScriptModel` (`objectProp` + `comparisonMode: ObjectComparison.Identity` when model items are stable JS object references, skipping recursive `qjsValueStructuralEq` property walks) and modify/diff incrementally. Never rebuild and assign a raw JavaScript array directly to `ListView.model` on changes, as it forces the view to destroy and recreate all delegates.
*   **Rule (Batch Reactive Map/Object Updates):** Never update a reactive `property var` map via `Object.assign({}, map)` inside a loop (causes $O(N^2)$ shallow copies and $N$ binding-evaluation storms across all delegates). Accumulate all mutations into a single copy and assign once after the loop.
*   **Rule (Incremental Counters):** Maintain an integer counter variable incrementally in signal handlers (e.g., `unreadCount++` on new notifications) instead of counting active items by filtering or iterating arrays in a binding loop.

---

## 8. Lazy Loading & Lifecycle Registry Patterns

*   **Rule (Centralized Lifecycle Registry):** Overlay panels (ControlCenter, MediaPlayer, Dashboard, PowerProfile, Hub, SystemMonitor, etc.) use native `Loader` or `LazyLoader` registered with `MatusOverlays.registerOverlay(key, loader, warm)`. Cold toggles route through `MatusOverlays.requestOverlay(key, method, args)` with asynchronous pending dispatch.
*   **Rule (Window-Hosting Loaders = `LazyLoader`):** Loaders whose content root is a window (`PanelWindow`, `MatusFloatingWindow` — PowerMenu, Hub, MatusConfirmPopup, SnipThumbnail, OSD, Polkit) use Quickshell's native `LazyLoader` with inline children (no `sourceComponent`). Semantics vs `Loader`: `.item` still works, `active: true` creates synchronously, `activeAsync` loads in frame gaps (use for fire-and-forget surfaces like notification toasts), and there is **no `onLoaded` signal** — `requestOverlay` dispatches its pending toggle right after sync activation via `notifyLoaded`. Item-hosting loaders keep `Loader`.
*   **Exception (Persistent Toast Surface):** Notifications is deliberately NOT loader-hosted — it is a permanent direct child of `ShellOverlays` that unmaps itself while empty (`visible: hasPopups`), because recreating the `PanelWindow` per notification burst churned Wayland surfaces on every toast. Unmapped = zero buffers and no input, so steady-state cost is one idle window object tree.
*   **Rule (Modal Dialogs & Cold Overlays):** Use destroy-on-close loaders that reset `active = false` on `closeFinished` (Hub, SystemMonitor, ActiveWindow, SystemTray, PowerMenu, Polkit, AreaPicker).
*   **Pattern (Lazy-Init-Then-Persist):** For components that are rarely used but must respond instantly once activated without surface recreation latency (e.g., the OSD overlay), start with `active: false`, activate on first use, and keep them loaded thereafter (performance.md §8):
```qml
LazyLoader {
    id: osdLoader
    active: false
}
function triggerOsd() {
    root.shouldShow = true
    if (!osdLoader.active) osdLoader.active = true
}
```

---

## 9. Window Layout & Margin Updates

*   **Rule (Throttled Margin Updates):** When animating coordinates on a `PanelWindow`, compositor-side calculations are expensive. Only update `WlrLayershell.margins` when the integer position changes, preventing sub-pixel floating-point updates on every animation frame:
```qml
property int _lastMarginY: 0
onScreenYChanged: {
    var y = Math.round(screenY);
    if (y !== _lastMarginY) {
        _lastMarginY = y;
        WlrLayershell.margins.top = y;
    }
}
```

---

## 10. UI Inputs & Write Debouncing

Continuous UI events (slider drags) can flood system backends. Decide between live or release-only updates based on write costs:

| Write Target | Mode | Rationale |
|---|---|---|
| **Theming (Fonts, radius)** | **Live** | Interactive feedback is necessary; visual changes are fast. |
| **Pipewire Volume** | **Live** | Sub-millisecond IPC writes are safe. |
| **Backlight (logind D-Bus)** | **Live** | In-memory D-Bus writes via Go daemon are non-blocking. |
| **Night Light (Go Daemon)** | **Release-Only** | Daemon smoothly transitions target Kelvin temperature. |
| **ddcutil (Monitors)** | **Release-Only** | I2C writes take up to 100ms; Go daemon channel-debounces writes (500ms). |
| **Idle Timeout Slider** | **Release-Only** | Recreates Wayland listeners; rapid writes crash the compositor. |

*   *Implementation:* Set `updateOnRelease: true` on `MatusSliderRow` to only fire the update signal when the slider is released.

---

## 11. High-Frequency Rendering & Audio Visualisers (`ShaderEffect` vs `Canvas`)

Continuous rendering at 60 Hz (such as audio visualisers) will overwhelm the single-threaded QML engine if implemented via software rasterization:
*   **Rule (No Full-Screen 2D Canvas):** Never use QML `<Canvas>` with a 2D context (`getContext("2d")`) for screen-wide or high-frequency procedural drawing. Path operations (`quadraticCurveTo`, `arc`, `fill`, `createLinearGradient`) execute on the GUI thread, taking 10–25ms+ per frame and stalling the entire shell.
*   **Pattern (1-Pixel Data Texture + `ShaderEffect`):** Pass dynamic bar arrays into the GPU pipeline via a 1-pixel-high offscreen `Canvas` where each bar level is drawn as a 1x1 grayscale texel (`<0.02ms` CPU time). A `ShaderEffectSource` feeds this into a `ShaderEffect` running a compiled fragment shader (`.frag.qsb`), offloading all curve generation, anti-aliasing, and gradients to the GPU. (`renderTarget` note: Qt 6 ignores this property entirely — `FramebufferObject` included; `Canvas.Image` is the only supported target per qquickcanvasitem.cpp — so any value works and none of them can leak.)
*   **Pattern (Zero-Allocation Stream Parsing & Frame Suppression):** Cava audio parsing, refcounting, 5s silence gating, and `framesEqual` delta suppression run in the Go daemon (`backend/internal/cava/cava.go`) before broadcasting over `matus.sock`. Any QML-side high-frequency stream parser must likewise avoid per-frame allocations (`String.split()`, `Array.map()`, `.push()`) and skip redundant property reassignments.
*   **Rule (Gate All Infinite Animations on `visible`):** Every `Animation` with `loops: Animation.Infinite` and every `FrameAnimation` must include `visible` in its `running` binding (e.g., `running: root.running && root.visible`) so hidden components never wake the Qt render thread at 60fps.
*   **Rule (Silence Auto-Sleep):** Deactivate visualiser loaders after 3–5 seconds of silence, tearing down shader and texture resources until audio resumes.

---

## 12. RAM & VRAM Optimization Guards

*   **Rule (Universal `sourceSize` Bounding):** Never instantiate `Image` without `sourceSize` (or constrained layout bounds). Unbounded `Image` instances decode at native image resolutions into 32-bit RGBA buffers (33+ MB per 4K image). Always constrain with `sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))` or explicit token sizing.
*   **Rule (`cache: false` on Transient/Dynamic Images):** For dynamic image URLs (album art, screen snip thumbnails, clipboard images, downloaded wallpapers, user avatar), set `cache: false` to prevent retention in Qt's global texture cache.
*   **Exception (wallpaper still images):** `WallpaperContent.qml` deliberately uses `cache: true` for wallpaper stills — the lockscreen loads the same URL synchronously (`LockscreenSurface.qml` `asynchronous: false`, avoiding a black flash on lock), which stays cheap only when it hits the desktop layer's referenced pixmap entry (cache key = url + `sourceSize`; `LockscreenSurface` decodes at the desktop's parallax zoom regardless of its own parallax setting). Do not flip these back to `cache: false`.
*   **Rule (Selective Warm Loaders & Centralized Inactivity Eviction):** Warm overlays (registered `warm: true` in `MatusOverlays`) are automatically evicted by a shared 5-minute idle eviction timer and flushed on system sleep, lock, or screen-off. Detail viewports (`MatusDetailHost`) maintain local warmth with a 5-minute inactivity timer.
*   **Rule (Macro-Only `gc()`):** Never call `gc()` in hot rendering or user interaction paths. Only invoke `gc()` on macro lifecycle transitions (screen sleep, session lock, modal hub destruction) after flushing loaders.
*   **Rule (List Virtualization over Repeater):** Scanned or dynamic dataset views (networks, Bluetooth, history) must use virtualized `ListView` rather than `Repeater` to avoid bulk item tree allocation. For capped scan lists, a service-side bounded slice (e.g. Bluetooth's `.slice(0, 20)` after sorting) is the accepted alternative.
*   **Rule (Virtualized `ListView` Delegate Discipline):** Inside `reuseItems: true` `ListView` delegates:
    *   Use flat anchored positioning (`Item` + `Column` + `anchors`) rather than `RowLayout`/`ColumnLayout` (`QGridLayoutEngine` constraint solving per delegate).
    *   Never use `MatusConnectedRect` inside a `ListView` delegate `Item` (its `ConnectedRowLayout.schedule(..., Qt.callLater)` sibling-walking and `Connections { onChildrenChanged }` fire on every selection/hover/reuse for zero effect); use a plain `Rectangle` (e.g., `LauncherRowBackground`).
    *   Snap `Behavior` animations on `ListView.onReused` (`animateTransitions = false`, re-enabled via `Qt.callLater`) so recycled delegates do not animate from their previous pooled row's state.
    *   Hoist single-instance overlays (e.g. `WallpaperView`'s source-colour `swatchDock`) out of per-item delegates into the host view, and gate per-delegate loading indicators behind `Loader { active: ... }`.
*   **Rule (Single-Timer Merging):** Merge high-frequency per-item timers (e.g. notification popup countdowns) into a single centralized service timer that only ticks while active items exist.

---

## 13. High-Frequency Timers & Retain/Release Service Throttling

Popout services running high-frequency animation timers (`MatusStopwatchService` at ~30 FPS / 33ms, `MatusTimerService` at 250ms) must not run unthrottled when no consumers are active:
*   **Pattern (Declarative `MatusServiceRef` Reference Counting):** Services expose `retain()` and `release()` methods tracking `retainedCount`. Consumers declare `MatusServiceRef { service: TargetService }` (`qs.Core`), which automatically retains on completed and releases on destruction with built-in idempotency guards.
*   **Behavior on Release:** High-frequency timers step down to 1000ms (1 Hz) or pause completely when `retainedCount === 0`.
*   **Exception:** `MatusNightLightService` is not refcount-gated — its `retain()`/`release()` are documented no-ops and the 60s schedule timer runs whenever night light is enabled, since scheduled day/night transitions must apply headless.
*   **Rule (Wall-Clock Anchoring):** Never accumulate time via periodic delta increments (`elapsed += interval`). Anchor all time calculations to immutable start/target wall-clock timestamps (`Date.now()`). This guarantees mathematical precision across timer rate switches, suspend/resume, and frame drops.
*   **Rule (Idempotent UI Guards):** UI components directly invoking service `retain()` / `release()` must use `MatusServiceRef` or an idempotent local boolean guard (`property bool held: false`) across `isOpen`, `Component.onCompleted`, and `Component.onDestruction` to prevent reference count leaks (gotcha §24).

---

## 14. Decoupled Root Shadow FBOs from Interactive Subtrees

*   **Anti-Pattern:** Placing `layer.enabled: true` and `MultiEffect` drop-shadows on a root card container that wraps interactive child components (clocks, typing input fields, avatar images, buttons). Every cursor keystroke, password dot, or clock tick marks the child dirty, forcing Qt Scene Graph to re-render the entire window-sized shadow FBO texture.
*   **Pattern (Sibling Shadow Decoupling):** Separate the shadow into an inert sibling background rectangle (`mainCard` with `MultiEffect` shadow behind `subCard` content). The dynamic child tree lives in `subCard` without layers, allowing clock ticks and keystrokes to repaint local quads with zero FBO re-renders.

---

## 15. Lazy-Init Capture & Overview Overlays with Sleep/Lock Flush

Fullscreen overlay windows (`ScreenSnip`, `ScreenRecorder`, `ColorPicker`, `WorkspaceOverview`) spanning all monitors allocate large Wayland surfaces, compile shaders, decode fullscreen wallpapers, and register client listeners:
*   **Rule (Lazy Variants Model):** Gate `Variants.model` on an initialization flag (`model: root.initialized ? Quickshell.screens : []`), setting `initialized = true` only on first shortcut trigger.
*   **Rule (Sleep/Lock Flush):** Bind `MatusIdleService.sleepRequested` and `MatusState.sessionLocked` (or `MatusLockService.locked`) to tear down overlay window variants (`initialized = false`), flushing VRAM surfaces while the user is away (and after close animation completes for `WorkspaceOverview`).

---

## 16. Compositor Blur & Live Wallpaper (`skwd-walld`) Interaction

Live video/shader wallpapers (`skwd-walld` / `skwd-wall-vk`) continuously submit frames to Hyprland, preventing deep GPU idle states (e.g., NVIDIA P8) and causing P3 ↔ P5 clock hunting in `nvtop` when composited every frame:
*   **Rule (Pause Live Wallpapers When Covered):** Use `wallpaper.pauseOnWindow` (`MatusWallpaperService` → `skwd_set_paused`) to pause `skwd-walld` when windows are visible on the workspace, dropping `skwd-wall-vk` to 0% GPU/NVDEC.
*   **Rule (Suppress Frost/Blur in Fullscreen & Game Mode):** `MatusWindowFrost._frostActive()` must disable `matushell:frost` and shell `WindowBlur` when a monitor is fullscreen or when Game Mode is active (gated by `services.gamemode.disableWindowBlur`).



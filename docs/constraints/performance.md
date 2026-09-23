# Performance Constraints & Guidelines
`Keywords: performance, budget, 8ms, layer.enabled, MultiEffect, process spawn, FileView, SystemClock, JSON.parse, pragma library, ListModel, debounce, updateOnRelease, margins`

The QML event loop is single-threaded. Any operation taking longer than **8ms** drops frames, causing visual jank. Follow these strict performance limits.

---

## 1. GPU Offscreen Buffering (`layer.enabled`)

Setting `layer.enabled: true` allocates an offscreen GPU texture.
*   **Rule (Animations):** Only enable layers during spatial transforms (scale/opacity animations): `layer.enabled: panelAnim._animating`.
*   **Rule (Static / Simple Items):** Never use `layer.enabled` on solid rectangles, scrims, or simple container items.
*   **Rule (Resizing Items):** Never use layers on components whose size is animating (e.g., detail expansion, list filtering). The GPU texture is re-allocated every frame as size changes, causing frame drops and visual artifacts.
*   **Exception (Self-Masking Panels):** The rule above is overridden by panels that follow the [`ShaderEffectSource` self-masking architecture](../ui/advanced-masking.md) (e.g., the Drawers panel). There `layer.enabled` must stay `true` permanently — even while the shape group's size animates — because the flattened FBO *is* the mask texture; without it `MultiEffect` has nothing to cut against and nothing renders. The per-frame reallocation is the cost of seam-free transparency. If such a panel ever janks during morph, switch to a fixed-max-size bounding box; never disable the layer.

---

## 2. Masking with `MultiEffect`

To mask items to rounded shapes (like progress fills) performantly:
*   **Pattern:** Use an invisible `Rectangle` with `layer.enabled: true` as the mask source, and apply a `MultiEffect` on the visible item only when it is active:
```qml
import QtQuick.Effects

Rectangle {
    id: progressMask
    anchors.fill: parent
    radius: parent.radius
    visible: false
    layer.enabled: true
}

Item {
    anchors.fill: parent
    visible: isHolding
    layer.enabled: isHolding
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: progressMask
        maskSpreadAtMin: 1
        maskThresholdMin: 0.5
    }
    // ... visible content here
}
```
*   **Rule:** For simple rectangular clipping, use `clip: true` instead. Only use `MultiEffect` for complex rounded or custom shape masks.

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

---

## 5. File I/O & JSON Parsing

*   **Rule (watchChanges):** Use `FileView` with `watchChanges: true` for in-place files (e.g., `/proc/meminfo`). Do not call `cat` via `Process`.
*   **Rule (JSON.parse):** Never place `JSON.parse` inside a property binding (re-evaluates on every change). Parse inside `onLoaded` signal handlers and store the result in a writable `property var`.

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
2.  **Debounce Keystrokes:** Run the filtering logic inside a debounced `Timer` (e.g., 60ms) to prevent executing queries for intermediate keystrokes during rapid typing.

---

## 7. Model Updates & Counters

*   **Rule (Incremental Model Updates):** For `ListView` models, use a QML `ListModel` and modify it incrementally using `.append()`, `.remove()`, or `.set()`. Never rebuild and assign a new JavaScript array on changes, as it forces the view to destroy and recreate all delegates.
*   **Rule (Incremental Counters):** Maintain an integer counter variable incrementally in signal handlers (e.g., `unreadCount++` on new notifications) instead of counting active items by filtering or iterating arrays in a binding loop.

---

## 8. Lazy Loading Patterns

*   **Rule (Modal Dialogs):** Use `Loader { active: false }` for confirm popups or settings pages that the user rarely accesses.
*   **Pattern (Lazy-Init-Then-Persist):** For components that are rarely used but must respond instantly once activated (e.g., the OSD overlay), start with `active: false`, activate on first use, and keep them loaded thereafter. This avoids Wayland surface creation lag on subsequent triggers:
```qml
Loader {
    id: osdLoader
    active: false
    visible: active && root.shouldShow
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
*   **Pattern (1-Pixel Data Texture + `ShaderEffect`):** Pass dynamic bar arrays into the GPU pipeline via a 1-pixel-high offscreen `Canvas` (`renderTarget: FramebufferObject`) where each bar level is drawn as a 1x1 grayscale texel (`<0.02ms` CPU time). A `ShaderEffectSource` feeds this into a `ShaderEffect` running a compiled fragment shader (`.frag.qsb`), offloading all curve generation, anti-aliasing, and gradients to the GPU.
*   **Pattern (Zero-Allocation Parser & Frame Suppression):** High-frequency stream parsers (like Cava) must never use `String.split()`, `Array.map()`, or `.push()` inside `SplitParser.onRead` (creates thousands of transient objects per second in Qt V4 engine). Parse character codes in place (`charCodeAt`) into a reused scratch buffer, and perform a frame-equality check (`framesEqual`) to skip property reassignment when levels are unchanged.
*   **Rule (Silence Auto-Sleep):** Deactivate visualiser loaders after 3–5 seconds of silence, tearing down shader and texture resources until audio resumes.

---

## 12. RAM & VRAM Optimization Guards

*   **Rule (Universal `sourceSize` Bounding):** Never instantiate `Image` without `sourceSize` (or constrained layout bounds). Unbounded `Image` instances decode at native image resolutions into 32-bit RGBA buffers (33+ MB per 4K image). Always constrain with `sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))` or explicit token sizing.
*   **Rule (`cache: false` on Transient/Dynamic Images):** For dynamic image URLs (album art, screen snip thumbnails, clipboard images, downloaded wallpapers, user avatar), set `cache: false` to prevent retention in Qt's global texture cache.
*   **Rule (Selective Warm Loaders & Inactivity Eviction):** Warm loaders (`retainOnClose: true`) must use `inactivityInterval` (default 5 minutes) to automatically flush inactive component trees from heap memory.
*   **Rule (Macro-Only `gc()`):** Never call `gc()` in hot rendering or user interaction paths. Only invoke `gc()` on macro lifecycle transitions (screen sleep, session lock, modal hub destruction) after flushing loaders.
*   **Rule (List Virtualization over Repeater):** Scanned or dynamic dataset views (networks, Bluetooth, history) must use virtualized `ListView` rather than `Repeater` to avoid bulk item tree allocation. For capped scan lists, a service-side bounded slice (e.g. Bluetooth's `.slice(0, 20)` after sorting) is the accepted alternative.
*   **Rule (Single-Timer Merging):** Merge high-frequency per-item timers (e.g. notification popup countdowns) into a single centralized service timer that only ticks while active items exist.



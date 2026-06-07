## Performance Best Practices

How to keep Matushell responsive and avoid main-thread jank. The QML thread is single-threaded — any operation that takes longer than ~8ms causes visible frame drops. Follow these rules to stay within budget.

### When to read this doc

- Adding a new service that polls system state at an interval
- Building a panel or component with animations, transitions, or complex visual trees
- Experiencing stutter, frame drops, or sluggish UI
- Deciding between Process, FileView, API, or QML Timer for reading system data
- Creating ListViews, models, or counters that update frequently
- Adding any new `Process` usage or polling timer

---

### 1. `layer.enabled` — only when needed

`layer.enabled: true` promotes an item to an offscreen GPU texture. This is expensive — it forces a GPU texture allocation and an extra compositing pass every frame. Only enable it when the item actually needs GPU-composited transforms (scale, opacity) during a transition, or when used as a mask source for `MultiEffect`.

```qml
// Correct: only enable during panel open/close animation
layer.enabled: panelAnim._animating

// Correct: only enable while the masked effect is visible
layer.enabled: cell.isHolding

// Wrong: always-on texture allocation
layer.enabled: true
```

Rules:
- **Panel open/close animation**: `layer.enabled: panelAnim._animating` on the content that scales/fades.
- **Detail expand/collapse**: Do NOT use `layer.enabled`. The transform range is small enough for software rendering.
- **Items with animated height**: Do NOT use `layer.enabled` on items whose height changes during animation (`MatusDetailHost` expand/collapse, results list population, lyrics expand). The GPU texture is re-allocated on every frame as the item resizes — this causes visual artifacts ("weird bounces") and lower effective frame rate. The clip rect during height changes is handled by the GPU's scissor test without re-rasterizing clipped children, so direct rendering is already efficient.
- **Simple rectangles** (scrim overlays, solid-color backgrounds): Never use `layer.enabled`. They render faster without it.
- **Icons in animated containers**: If the parent already has `layer.enabled`, the child inherits the GPU compositing. Don't duplicate it.
- **Circular clipping for icons**: Use `clip: true` on a `Rectangle` with `radius: width / 2` instead of `layer.enabled: true`. The FBO overhead of `layer.enabled` is not justified for simple shape clipping.

#### Failed approaches: layer.enabled on resizing content

Tried extending `layer.enabled` to cover the entire time a panel is visible, not just during open/close:

- **Launcher** (`contentRect`): `layer.enabled: root._animating || root.isOpen` — caused "weird bounces" during the repopulate animation. The height changes dramatically (searchField-only → full results list), forcing GPU texture re-allocation on every resize frame. The rapid texture churn creates visible artifacts.
- **MediaPlayer** (`contentRect`): `layer.enabled: panelAnim._animating || root.isOpen` — caused "low hertz" feel during lyrics expand/collapse (`MatusDetailHost` height animation). The texture re-allocation overhead per frame is slower than direct rendering, making the animation look like it's running at a low frame rate.
- **LauncherContent** (root `Item`): `layer.enabled: true` — content changes on every keystroke (filter results), forcing constant re-renders to texture. Also redundant when parent `contentRect` has `layer.enabled` during animation.

**Key insight**: `layer.enabled` helps when the item's **transform** (scale, opacity, position) is animated on a **fixed-size** surface. It hurts when the item's **size** itself is animated — the texture re-allocation cost exceeds the rendering savings. The ControlCenter's `NetworkDetail` expand/collapse proves that direct rendering handles height animations smoothly without `layer.enabled`.

---

### 1b. Masking with `MultiEffect`

Use `QtQuick.Effects.MultiEffect` to mask items to rounded shapes (progress fills, overlays). The pattern: an invisible `Rectangle` with `layer.enabled: true` as the mask source, and a `MultiEffect` on the visible item.

```qml
import QtQuick.Effects

// Mask shape (invisible, promoted to texture)
Rectangle {
    id: progressMask
    anchors.fill: parent
    radius: parent.radius
    visible: false
    layer.enabled: true
}

// Content masked to the rounded shape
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

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * holdProgress
        color: Theming.withAlpha(Theming.primary, 0.3)
    }
}
```

Rules:
- **Mask source**: Always `visible: false` + `layer.enabled: true`. The mask is static — no performance cost beyond the initial texture.
- **Content item**: Use `layer.enabled: visibleCondition` so the GPU texture is only allocated while the effect is shown.
- **Only for non-rectangular clipping**: If you just need rectangular clipping, `clip: true` is cheaper. Use `MultiEffect` masking only when rounded corners or complex shapes are involved.
- **One mask per shape**: If multiple items share the same rounded shape, they can share the same mask source.

---

### 2. Process spawn costs

Every `Process { running: true }` is a `fork+exec` system call. Each spawn costs CPU and contributes to main-thread latency if many processes start simultaneously.

#### Keep intervals reasonable

Match the update frequency to what the user can actually perceive:

| Data | Recommended approach | Why |
|------|---------------------|-----|
| Clock time | `SystemClock` (precision: `Seconds`) | Native QS API, reactive property, zero Timer |
| Date | `SystemClock` (precision: `Hours`) | Native QS API, reactive property, zero Timer |
| Timezone | `Qt.formatDateTime(systemClock.date, "t")` | Derived from SystemClock, no separate timer |
| CPU usage | FileView on `/proc/stat` at 2s | Zero-cost kernel file read |
| Memory usage | FileView on `/proc/meminfo` at 2.5s | Zero-cost kernel file read |
| Network state | Event-driven or 5s+ | Only matters when connectivity changes |
| Audio volume | API-driven (`PwObjectTracker`) | Zero-cost reactive properties |
| Backlight brightness | `FileView` on `/sys/class/backlight/*/brightness` with `watchChanges: true` | Zero-cost kernel file read, inotify-based — no Timer needed |
| External monitor brightness (DDC/CI) | On-demand `ddcutil` only | I2C bus access is extremely slow — never poll |
| Apple Studio Display brightness | On-demand `asdbctl` only | USB HID — fast, but still startup-only to avoid unnecessary spawns |
| Bluetooth state | Process at 10s+ | No kernel file alternative |

#### CRITICAL: Avoid timer convergence

**This is the most common cause of consistent stuttering in Quickshell shells.**

When multiple polling timers run at similar intervals (e.g., 3s audio + 3s display + 2s CPU + 2.5s memory), they periodically converge on the same frame. Each timer fires independently, but their phases drift in and out of sync. When 2-4 timers fire in the same frame, the compound `fork+exec` cost can exceed the 8ms frame budget, causing a visible stutter.

This creates a characteristic **consistent stutter every few seconds** that is especially noticeable during GPU-intensive tasks like gaming.

```qml
// Wrong: two timers at the same interval, unsynchronized
Timer { interval: 3000; repeat: true; onTriggered: audioRefresh() }
Timer { interval: 3000; repeat: true; onTriggered: brightnessRefresh() }

// Correct: eliminate the polling entirely
// - Audio: use Pipewire PwObjectTracker (reactive properties)
// - Backlight: use FileView on /sys/class/backlight with watchChanges: true (inotify)
// - External monitor: read once at startup, trust optimistic updates (ddcutil/asdbctl)
```

Prevention strategies (in order of preference):
1. **Eliminate the polling** — use Quickshell APIs, FileView, or event-driven patterns instead
2. **Stagger intervals** — if polling is unavoidable, use different intervals (3s, 4s, 5s) so they don't converge as frequently
3. **Consolidate into a single timer** — one timer that refreshes multiple services sequentially, avoiding parallel spawns

#### CRITICAL: Never poll ddcutil or asdbctl on a timer

`ddcutil getvcp` reads monitor brightness via the I2C bus. I2C communication is inherently slow (10-100ms per read) compared to local file or API access. **Polling ddcutil on a timer causes consistent stuttering**, especially during GPU-intensive tasks like gaming.

`asdbctl get` reads Apple Studio Display brightness via USB HID. While faster than I2C, it is still an external process spawn and should follow the same startup-only pattern to avoid unnecessary overhead.

```qml
// CRITICAL WRONG: polling ddcutil every 5 seconds
Timer {
    interval: 5000
    repeat: true
    onTriggered: ddcReadProc.running = true  // fork+exec + I2C bus access
}

// Correct: read once at startup, trust optimistic updates
// Uses Quickshell.execDetached() for fire-and-forget writes
Process {
    id: ddcReadProc
    command: ["ddcutil", "-b", bus, "getvcp", "10", "--brief"]
    // Only runs at startup, never on a timer
}

function setBrightness(percent) {
    root.brightness = percent;  // Optimistic local update
    Quickshell.execDetached(["ddcutil", "-b", bus, "setvcp", "10", String(percent)]);
    // Do NOT read back after write — the I2C bus is too slow
    // Trust the optimistic update
}
```

Rules:
- **Read once at startup** via `Component.onCompleted` or after backend detection
- **Trust optimistic updates** — `setBrightness()` updates the local property immediately, then writes in the background
- **Never read-back after write** — the monitor may not have applied the change yet, and the read will return stale data that overwrites the optimistic update
- **Use `Quickshell.execDetached()`** for writes — fire-and-forget, no managed Process objects needed
- **DDC rate limiting** — use a 500ms debounce timer for DDC writes to coalesce rapid slider/scroll events into a single I2C command

#### Consolidate cascading Process chains

Avoid chains where Process A's `onExited` spawns Process B, whose `onExited` spawns Process C. Each step adds latency and blocks the main thread.

```qml
// Wrong: 4 sequential nmcli calls
Process { id: ethProc; onExited: wifiProc.running = true }
Process { id: wifiProc; onExited: ethStateProc.running = true }
Process { id: ethStateProc; onExited: wifiStateProc.running = true }
Process { id: wifiStateProc; /* finally done */ }

// Correct: single nmcli call with multiple fields
Process {
    command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION,DEVICE", "dev", "status"]
    stdout: StdioCollector {
        onStreamFinished: {
            // parse all device types and states from one output
        }
    }
}
```

#### Use `Scope` to share processes across screens

From the Quickshell docs: when using `Variants` to create per-screen windows, move shared `Process` and `Timer` instances outside the delegate into a parent `Scope`. This prevents N redundant instances (one per monitor).

```qml
// Wrong: Process + Timer created for each screen
Variants {
    model: Quickshell.screens
    delegate: PanelWindow {
        Process { command: ["date"]; /* duplicated per screen */ }
        Timer { interval: 1000; /* duplicated per screen */ }
    }
}

// Correct: shared process, per-screen display
Scope {
    Process { id: dateProc; command: ["date"]; running: true; /* ... */ }
    Timer { interval: 1000; repeat: true; onTriggered: dateProc.running = true }

    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            // only the display element, shared data from Scope
        }
    }
}
```

---

### 3. Use `FileView` instead of Process for file reading

When reading files that update in-place (like `/proc/meminfo`, `/proc/stat`, or config files), use `Quickshell.Io.FileView` with `watchChanges: true` instead of spawning `cat` processes on a timer. FileView uses inotify/file-system watchers — zero polling, zero process spawns.

```qml
import Quickshell.Io

FileView {
    path: "/proc/meminfo"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
        var lines = text().split("\n");
        // parse MemTotal, MemAvailable, etc.
    }
}
```

**Important:** `reload()` is asynchronous. Never parse the file content immediately after calling `reload()` — use `onLoaded` instead, which fires after the reload completes and `text()` contains the new content.

When FileView is the right choice:
- Reading `/proc/*` files that the kernel updates in-place
- Watching config files that change on disk (e.g., matugen color output)
- Any file where you only need to react to changes, not poll
- Reading `/sys/class/backlight/*/brightness` and `/sys/class/backlight/*/max_brightness` for local backlight control

When Process is still the right choice:
- Running commands that do computation (`nmcli`, `ddcutil`)
- One-shot commands with arguments that change each time
- Commands that produce output and then exit

#### Prefer Quickshell APIs over Process polling

Before spawning a Process to poll system state, check if Quickshell provides a native API with reactive properties. These are zero-cost — no `fork+exec`, no parsing, no timer — just property bindings that update automatically.

```qml
// CRITICAL WRONG: spawning wpctl every 3 seconds
Timer {
    interval: 3000
    repeat: true
    onTriggered: {
        sinkVolProc.running = true;   // fork+exec #1
        sourceVolProc.running = true; // fork+exec #2
    }
}

// Correct: use Pipewire PwObjectTracker for reactive audio properties
import Quickshell.Services.Pipewire

PwObjectTracker {
    objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(n => n !== null)
}

Connections {
    target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
    enabled: !!Pipewire.defaultAudioSink && !!Pipewire.defaultAudioSink.audio

    function onVolumeChanged() {
        root.outputVolume = Math.round(Pipewire.defaultAudioSink.audio.volume * 100);
    }

    function onMutedChanged() {
        root.outputMuted = Pipewire.defaultAudioSink.audio.muted;
    }
}
```

Available Quickshell APIs that replace Process polling:
- **Audio**: `Quickshell.Services.Pipewire` — `PwNode.audio.volume`, `PwNode.audio.muted` (requires `PwObjectTracker`)
- **Clock/Date**: `Quickshell.SystemClock` — reactive `date` property with configurable precision (Seconds/Minutes/Hours)
- **Bluetooth**: `Quickshell.Bluetooth` — adapter state, device listing
- **Idle detection**: `Quickshell.Wayland.IdleMonitor` — native Wayland protocol
- **Notifications**: `Quickshell.Services.Notifications` — full notification server

---

### 4. Use `SystemClock` for time/date display

For clock and date display, use Quickshell's `SystemClock` type instead of streaming subprocesses or `new Date()` + Timer. `SystemClock` provides a reactive `date` property that auto-updates at the configured precision — zero Process spawns, zero Timers, zero JS overhead.

```qml
// Wrong: persistent streaming subprocess, SplitParser fires every second
Process {
    command: ["sh", "-c", "while true; do date '+%H:%M:%S'; sleep 1; done"]
    running: true
    stdout: SplitParser {
        onRead: data => {
            var t = data.trim();
            timeString = t.substring(0, 5);
        }
    }
}

// Also wrong: new Date() + Timer (see naming collision note below)
function _updateTime() {
    var d = new Date();
    var h = d.getHours().toString().padStart(2, "0");
    var m = d.getMinutes().toString().padStart(2, "0");
    timeString = h + ":" + m;
}

Timer { interval: 1000; running: true; repeat: true; onTriggered: _updateTime() }

// Correct: SystemClock — native Quickshell API, reactive property binding
import Quickshell

SystemClock {
    id: systemClock
    precision: SystemClock.Seconds  // or .Minutes, .Hours
}

readonly property string timeString: Qt.formatTime(systemClock.date, "hh:mm")
readonly property string fullTimeString: Qt.formatTime(systemClock.date, "hh:mm:ss")
readonly property string dateString: Qt.formatDate(systemClock.date, "ddd, MMM d")
readonly property string fullDateString: Qt.formatDate(systemClock.date, "dddd, MMMM d, yyyy")
readonly property string timezoneString: Qt.formatDateTime(systemClock.date, "t")
```

**Why SystemClock over `new Date()` + Timer:**
- **Reactive properties**: `systemClock.date` is a QML property — bind to it directly with `readonly property`, no imperative update functions or Timers needed.
- **No naming collisions**: A QML file named `Date.qml` in the same directory shadows the JavaScript `Date` constructor. `SystemClock` avoids this entirely. If you must use `new Date()`, ensure no sibling QML file is named `Date.qml`.
- **Automatic precision**: Updates arrive within 50ms of the system clock changing. No manual Timer intervals to tune.
- **Formatting**: Use `Qt.formatTime()`, `Qt.formatDate()`, and `Qt.formatDateTime()` with standard Qt format strings — no manual `padStart()` or string concatenation needed.

**Pitfall: `Date.qml` shadows `new Date()`**. If a QML file named `Date.qml` exists in the same directory as a component that calls `new Date()`, the QML engine resolves `Date` to the QML component instead of the JavaScript constructor, causing `TypeError: Type error` at runtime. Use `SystemClock` to avoid this, or rename the file (e.g. `DateWidget.qml`).

Use streaming Processes only when:
- The output format is not achievable with `Qt.formatDateTime()` (very rare)
- The data source is a continuous stream (e.g., `journalctl -f`)
- The command produces output that cannot be replicated locally

---

### 5. JSON.parse in signal handlers, not property bindings

`JSON.parse()` is expensive. Never put it in a `readonly property` binding — QML re-evaluates the binding whenever any dependency changes, potentially re-parsing the same JSON on every frame.

```qml
// Wrong: re-parses on every evaluation
readonly property var colors: JSON.parse(colorFile.text())

// Correct: parse in onLoaded callback, store in a writable property
property var colors: ({})

FileView {
    path: colorFilePath
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.colors = JSON.parse(text())
}
```

---

### 5b. Large Static Datasets (`.pragma library`)

For very large, static JSON datasets (like a database of thousands of emojis), reading a raw `.json` file and running `JSON.parse()` at runtime will block the QML main thread. If this parsing happens when a UI component is instantiated, it will cause the opening animation to stutter and drop frames.

Instead, pre-compile the dataset into a JavaScript file using `.pragma library`.

```js
// assets/emojis.js
// Generated automatically from source
.pragma library
var data = [{"u":"😀","n":"grinning face", ...}, ...];
```

```qml
// EmojiView.qml
import "../../../assets/emojis.js" as EmojiDB

// Read EmojiDB.data directly in functions — do NOT copy it into a QML property.
// See the list<var> gotcha below.
```

**Why this works (Tradeoffs):**
- **Zero latency:** The `.pragma library` directive tells the QML engine that this file is a shared, stateful singleton. It is parsed exactly *once* when the library is first imported by the engine.
- **Memory tradeoff:** The parsed objects stay in RAM forever. This trades a negligible amount of background memory (~1-2 MB for 2,000 items) in exchange for buttery-smooth, stutter-free UI instantiation every time the panel opens.
- **When to use:** Use this pattern *only* for static, read-only data that ships with the shell (e.g., emojis, icon maps). For dynamic data or user config, stick to `FileView` + `JSON.parse()` in a signal handler.

#### CRITICAL: Never copy a `.pragma library` array into a `list<var>` property

Even though the library itself is parsed only once, assigning it to a strictly-typed QML property causes a hidden per-open cost.

```qml
// WRONG — causes a freeze every time the component is created
property list<var> _emojis: []

Component.onCompleted: {
    root._emojis = EmojiDB.data  // QML iterates all 3500+ items and wraps each one
}
```

When you assign a large JS array to `list<var>`, the QML engine deeply iterates the array and type-converts every element into a QML wrapper object. For 3,500 emojis this is a significant freeze that happens on **every component instantiation** — not just the first — because the component itself is recreated each time (e.g., when the user exits and re-enters emoji mode via the Launcher's `commandLoader`).

```qml
// CORRECT — reference EmojiDB.data directly, use property var for filtered results
// property var keeps the value as a raw JS reference (O(1) assignment, no wrapping)
property var _filteredEmojis: []

function _updateFilteredEmojis() {
    var source = EmojiDB.data  // direct reference, zero copy cost
    // ... filter into _filteredEmojis
}
```

**Rule:** Never store a `.pragma library` array in a `list<var>`. Use `property var` for any QML property that holds a reference to or a slice of the dataset. The raw JS reference is an O(1) pointer copy regardless of dataset size.

---

### 5c. Filtering Large Datasets

When a search/filter input operates on a large in-memory dataset (thousands of items), naive filtering blocks the QML thread on every keystroke. Two patterns combine to keep the UI within the 8ms frame budget:

#### Pattern 1 — Early Bailout Loop

Replace `Array.prototype.filter()` with a `for` loop that `break`s once the result count hits a ceiling. Since the UI can only display a fixed number of rows (e.g., 8 visible items, 50 pre-loaded), collecting 3,500 matches is pure waste.

```qml
// WRONG: always scans the full dataset and allocates potentially thousands of results
_filteredEmojis = _emojis.filter(function(e) {
    return e.s.indexOf(query) !== -1
})

// CORRECT: early-bailout loop — stops at 50 results, a few microseconds worst-case
readonly property int _maxResults: 50
property var _filteredEmojis: []

function _updateFilteredEmojis() {
    var query = filterText.toLowerCase().trim()
    var results = []
    var source = EmojiDB.data
    for (var i = 0; i < source.length; i++) {
        if (source[i].s.indexOf(query) !== -1) {
            results.push(source[i])
            if (results.length >= _maxResults)
                break
        }
    }
    _filteredEmojis = results
}
```

#### Pattern 2 — Debounce Keystrokes

Run the filter only after a short pause in typing, not on every individual keystroke. Typing a 6-letter word quickly would otherwise fire 6 filter iterations in one frame.

```qml
// Debounce: coalesces rapid keystrokes into a single filter call
onFilterTextChanged: searchDebounce.restart()

Timer {
    id: searchDebounce
    interval: 60   // imperceptible to the user, drops most intermediate calls
    repeat: false
    onTriggered: root._updateFilteredEmojis()
}
```

#### Failed Approach: Incremental Filtering

A third optimisation was attempted — reusing the previous filtered list as the search source when the new query is an extension of the old one (e.g. "sm" → "smi"). This is logically correct **only** when the previous result set is complete. Because the early-bailout loop caps results at 50, the previous set may be missing valid matches. Searching the subset then permanently loses those matches for the remainder of the session.

**Do not combine early-bailout with incremental filtering.** The bailout makes the full-scan fast enough that incremental filtering adds complexity and correctness risk with no practical gain.

#### Pre-computing search strings

The emoji picker avoids `toLowerCase()` and string concatenation inside the hot loop by pre-computing a single `s` field (name + tags, lowercased) in the Python build script (`scripts/fetch-emojis.py`). The inner loop then does one `string.indexOf()` per item — the cheapest possible comparison.

```js
// scripts/fetch-emojis.py — runs at build time, not at runtime
search_str = (item['label'] + " " + " ".join(tags)).lower()
result.append({"u": ..., "n": ..., "s": search_str})
```

Reference implementation: `Modules/Launcher/Commands/EmojiView.qml`.

---

### 6. Lazy-load heavy sub-components

Use `Loader { active: false }` for components that are rarely needed. The Loader creates no content until activated, saving memory and startup time.

```qml
// Only instantiate when user actually needs to enter a wifi password
Loader {
    active: false
    sourceComponent: MatusConfirmPopup {
        showInput: true
        inputPasswordToggle: true
        // ... popup config
    }
}
```

This pattern is especially important for:
- Modal dialogs and popups (MatusConfirmPopup instances)
- Detail panels that load on expansion
- Settings sections that the user may never visit

#### Lazy-init-then-persist pattern

For components like OSD overlays that are used infrequently but must respond instantly once activated, use the lazy-init-then-persist pattern: the Loader starts `active: false`, activates on first use, then stays `active: true` forever.

```qml
// Loader starts inactive — zero memory until first use
Loader {
    id: osdProgressLoader
    active: false
    visible: active && root.shouldShow

    sourceComponent: PanelWindow {
        visible: root.shouldShow
        // ... OSD content
    }
}

function showOsd(icon, value, muted) {
    root.osdIcon = icon;
    root.osdValue = value;
    root.shouldShow = true;
    // One-time activation — stays true forever after first keypress
    if (!osdProgressLoader.active)
        osdProgressLoader.active = true;
    hideTimer.restart();
}
```

Benefits:
- **Deferred creation**: No PanelWindow registered with the compositor until first use
- **No create/destroy cycles**: After first activation, visibility toggles instantly without Wayland surface churn
- **Memory savings**: Components that are never triggered consume zero resources

---

### 7. Throttle compositor margin updates

When animating `screenY` on a `PanelWindow`, the animation fires many frames per second. Only update `WlrLayershell.margins` when the integer position actually changes — updating every frame is wasteful since the compositor only needs pixel-aligned values.

```qml
// Wrong: updates margins every animation frame
Behavior on screenY { NumberAnimation { duration: 250 } }
// screenY change handler calls margins update

// Correct: only update when integer position changes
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

### 8. Incremental model updates

For `ListView` models, use `ListModel` with `append`/`remove`/`set` via signal handlers. Never rebuild a new JS array on every property evaluation — it triggers full delegate recreation and is O(n) every time.

```qml
// Wrong: rebuilds entire model on every change
readonly property var items: service.notifications.map(n => ({ title: n.title }))

// Correct: incremental updates via signal handlers
ListModel { id: notifModel }

Connections {
    target: service
    function onNotificationAdded(notif) {
        notifModel.append({ title: notif.title })
    }
    function onNotificationRemoved(index) {
        notifModel.remove(index)
    }
}
```

---

### 9. Maintain counters incrementally

Instead of iterating an array in a `readonly property` binding to compute a count, maintain an integer counter. This avoids O(n) iteration every time the binding is re-evaluated.

```qml
// Wrong: iterates on every read
readonly property int unreadCount: notifications.filter(n => !n.read).length

// Correct: maintained counter, O(1) reads
property int unreadCount: 0

function onNotificationAdded(notif) {
    if (!notif.read) unreadCount++;
}
function onNotificationRead(index) {
    unreadCount--;
}
```

---

### 10. Debounce continuous UI input (sliders, drags)

When a slider is bound to a reactive service property (MPRIS position, Pipewire volume, brightness), emitting updates on every drag frame can spam the service with IPC calls. This causes main-thread stalls, visual stutter, and "fighting" — the slider snaps between the dragged value and the service's echoed value arriving asynchronously.

**However, not all sliders should be debounced.** Live updates are a core part of the Material Expressive feel — watching the UI respond instantly to font scaling, corner rounding, and volume changes is intentional and desirable. The decision to debounce depends on the cost of the underlying write.

#### When to use live updates (default)

Live updates (`updateOnRelease: false`, the default) should be used when the write target is fast enough to handle continuous updates without degrading the UI:

| Target | Why live is safe |
|--------|-----------------|
| Pipewire volume | In-process IPC, sub-millisecond. The `PwObjectTracker` echo is handled by the `Binding { when: !slider.pressed }` guard in `MatusSliderRow`. |
| `brightnessctl` (backlight) | Writes to `/sys/class/backlight`, kernel handles natively. |
| `MatusConfig` visual properties (font, radius, padding, spacing) | JsonAdapter writes are buffered. Visual feedback is critical — the entire UI tree restructures as you drag. |
| `MatusConfig` layout properties (bar width, hugging strength) | Same as above — live visual feedback is the point. |

The `Binding { when: !slider.pressed; delayed: true }` in `MatusSliderRow` prevents reactive service echoes from overwriting the user's drag position. The slider visual stays locked to the user's finger/mouse until release.

#### When to use release-only updates (`updateOnRelease: true`)

Release-only updates should be used when the write target is expensive or has side effects that compound under continuous writes:

| Target | Why release-only |
|--------|-----------------|
| `MatusConfig` + `hyprsunset` restart | Each temperature change kills and restarts a Wayland protocol client process. Doing this 60 times/second would cause process churn. |
| `ddcutil` brightness (external monitors) | I2C bus access, 10-100ms per write. Service already has a 500ms DDC rate limiter, but preventing the initial flood is still important. |
| Any slider that triggers `Process` spawns | `fork+exec` on every frame exceeds the 8ms budget. |
| Idle Timeout settings | Changing an `IdleMonitor`'s `timeout` property deletes and recreates its Wayland `ext_idle_notification_v1` listener. Sending 60 create/destroy requests per second to the compositor breaks the idle listener completely. |

Set `updateOnRelease: true` on the `MatusSliderRow` instance. The slider visual and label still update in real-time during the drag (they bind to `slider.value` directly), but `sliderValueChanged` only fires once on release.

```qml
// NightLight temperature slider — restarts hyprsunset process on change
MatusSliderRow {
    title: "Night Temperature"
    updateOnRelease: true
    onSliderValueChanged: function(v) {
        MatusConfig.nightLightNightTemp = v;
        MatusNightLightService.applySettings();
    }
}
```

#### Custom drag components (MatusWaveSlider)

For custom drag interactions outside `MatusSliderRow` (like the media player seek bar), use the `_dragging` / `_dragValue` / `_effectiveValue` pattern to decouple visual state from service writes:

```qml
property bool _dragging: false
property real _dragValue: 0
readonly property real _effectiveValue: _dragging
    ? (_dragValue - from) / Math.max(1e-6, to - from)
    : (value - from) / Math.max(1e-6, to - from)

MouseArea {
    onPressed: function(mouse) {
        _dragging = true
        _updateDragValue(mouse.x)
    }
    onPositionChanged: function(mouse) {
        if (_dragging) _updateDragValue(mouse.x)
    }
    onReleased: function(mouse) {
        if (_dragging) {
            _updateDragValue(mouse.x)
            seekRequested(_dragValue)  // single IPC call on release
            _dragging = false
        }
    }
    onCanceled: _dragging = false
}
```

**Reference implementation:** `Components/MatusWaveSlider.qml` — the media player seek slider uses this pattern.

---

### 11. Safe Config Hot-Reloading (`FileView` + `JsonAdapter`)

When using `FileView { watchChanges: true }` combined with a `JsonAdapter`, you **must** implement a debounce pattern to avoid fatal race conditions. 

Text editors (like `nano`, `vim`, or VS Code) often save by creating a temporary file, deleting the original, and renaming the temp file. If `watchChanges` triggers instantly, Quickshell often tries to parse the JSON file while it is still half-written to the disk. This results in a `JSON Parse Error`, which causes the `JsonAdapter` to silently wipe all your loaded settings back to their defaults.

#### The Dual-Timer Debounce Pattern

To safely mix UI slider saves (internal) with text editor saves (external), use a blocking timer for internal writes and a delayed timer for external reads:

```qml
// Core/MatusConfig.qml
FileView {
    id: configFile
    path: root.configPath
    watchChanges: true
    blockLoading: true
    
    // 1. Intercept the file change
    onFileChanged: {
        if (!blockReloadTimer.running) {
            // It's an external text editor! Wait 100ms for the OS to finish writing.
            manualReloadTimer.restart();
        }
    }
    
    onAdapterUpdated: {
        if (_fileLoaded) {
            // 2. We are saving via the UI. Start a 500ms shield so onFileChanged ignores it.
            blockReloadTimer.restart();
            writeAdapter();
        }
    }
    
    // ...
}

Timer {
    id: blockReloadTimer
    interval: 500
}

Timer {
    id: manualReloadTimer
    interval: 100
    onTriggered: {
        configFile.reload(); // Safe to parse now
        root.configReloadedExternally(); // 3. Fire custom signal
    }
}
```

#### The External OSD Pattern
By separating internal vs external updates via the dual-timer pattern, you can emit a `configReloadedExternally()` signal exclusively from the `manualReloadTimer`. This allows you to show a "Config Reloaded" OSD notification when a user hits `Ctrl+S` in their terminal, without spamming the OSD when they drag a slider in the Settings UI.

---

### 12. Quick-reference checklist

Before submitting a new feature or service, verify:

- [ ] No `layer.enabled: true` on static or simple-rect items
- [ ] `layer.enabled` is conditional on `panelAnim._animating` (or equivalent)
- [ ] No cascading Process chains — consolidated into single commands
- [ ] Timer intervals match user-perceivable update rates (see table in section 2)
- [ ] No streaming `while true; sleep` Processes for data achievable with QML Timer + JS
- [ ] No `JSON.parse()` in `readonly property` bindings
- [ ] File-reading services use `FileView` with `watchChanges` instead of polling `cat` processes
- [ ] Heavy sub-components use `Loader { active: false }`
- [ ] Animated `PanelWindow` positions throttle margin updates to integer changes
- [ ] ListModels updated incrementally, not rebuilt from JS arrays
- [ ] Counters maintained incrementally, not computed by iterating arrays
- [ ] No ddcutil/asdbctl polling on a timer — startup-only reads, optimistic writes via `Quickshell.execDetached()`, no read-back
- [ ] No Process polling where a Quickshell API is available (Pipewire for audio, etc.)
- [ ] Polling timers at similar intervals are staggered to avoid convergence
- [ ] Clock/date uses `SystemClock` (native QS API), not streaming Processes or `new Date()` + Timer
- [ ] OSD and infrequently-used PanelWindows use lazy-init-then-persist pattern
- [ ] Sliders use `updateOnRelease: true` when writes trigger Process spawns or heavy I/O; live updates for visual properties and fast IPC
- [ ] `.pragma library` datasets are never copied into `list<var>` properties — use `property var` or reference the library directly
- [ ] Search/filter inputs on large datasets use an early-bailout `for` loop (not `.filter()`) with a result cap and a debounce `Timer`

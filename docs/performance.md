## Performance Best Practices

How to keep Matushell responsive and avoid main-thread jank. The QML thread is single-threaded — any operation that takes longer than ~8ms causes visible frame drops. Follow these rules to stay within budget.

### When to read this doc

- Adding a new service that polls system state at an interval
- Building a panel or component with animations, transitions, or complex visual trees
- Experiencing stutter, frame drops, or sluggish UI
- Deciding between Process, FileView, or API for reading system data
- Creating ListViews, models, or counters that update frequently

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
- **Simple rectangles** (scrim overlays, solid-color backgrounds): Never use `layer.enabled`. They render faster without it.
- **Icons in animated containers**: If the parent already has `layer.enabled`, the child inherits the GPU compositing. Don't duplicate it.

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

| Data | Recommended interval | Why |
|------|---------------------|-----|
| Clock time | 1s | Users notice sub-second drift |
| Date | 60s | Day changes are rare |
| Timezone | 3600s (1h) | Timezone changes are extremely rare |
| CPU usage | 2s | Trend is more useful than per-second jitter |
| Memory usage | 2s | Memory changes gradually |
| Network state | Event-driven or 5s+ | Only matters when connectivity changes |
| Audio volume | Event-driven | Poll only if no event system available |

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

When Process is still the right choice:
- Running commands that do computation (`top`, `nmcli`, `wpctl`)
- One-shot commands with arguments that change each time
- Commands that produce output and then exit

---

### 4. Quickshell JS engine limitations

Quickshell's QML JS engine is a restricted subset. Key gotchas:

- **`new Date()` throws TypeError inside QML functions and timers.** Use `Process` with the `date` command for any time formatting.
- **`JSON.parse()` works** but should never be used in `readonly property` bindings (see section 5).

```qml
// Wrong: crashes at runtime
Timer {
    onTriggered: {
        var now = new Date(); // TypeError
    }
}

// Correct: use Process with date command
Process {
    command: ["date", "+%H:%M:%S"]
    stdout: StdioCollector {
        onStreamFinished: clockText = this.text.trim()
    }
}
```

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

### 6. Lazy-load heavy sub-components

Use `Loader { active: false }` for components that are rarely needed. The Loader creates no content until activated, saving memory and startup time.

```qml
// Only instantiate when user actually needs to enter a wifi password
Loader {
    active: false
    source: "WifiPasswordPopup.qml"
    onLoaded: item.open()
}
```

This pattern is especially important for:
- Modal dialogs and popups (WifiPasswordPopup, ConfirmActionPopup)
- Detail panels that load on expansion
- Settings sections that the user may never visit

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

### 10. Quick-reference checklist

Before submitting a new feature or service, verify:

- [ ] No `layer.enabled: true` on static or simple-rect items
- [ ] `layer.enabled` is conditional on `panelAnim._animating` (or equivalent)
- [ ] No cascading Process chains — consolidated into single commands
- [ ] Timer intervals match user-perceivable update rates (see table in section 2)
- [ ] No `new Date()` in QML functions (use `Process` with `date`)
- [ ] No `JSON.parse()` in `readonly property` bindings
- [ ] File-reading services use `FileView` with `watchChanges` instead of polling `cat` processes
- [ ] Heavy sub-components use `Loader { active: false }`
- [ ] Animated `PanelWindow` positions throttle margin updates to integer changes
- [ ] ListModels updated incrementally, not rebuilt from JS arrays
- [ ] Counters maintained incrementally, not computed by iterating arrays

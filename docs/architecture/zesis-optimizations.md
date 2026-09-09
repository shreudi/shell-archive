# High-Performance Shell Patterns (Zesis Reference)
`Keywords: zesis, performance, GPU shaders, 1D texture, ShaderEffectSource, scheduleUpdate, 1x1 window, wantsMinimalSize, VRAM, zero-allocation parser, athroisma, on-demand daemon, RegionShape.Ellipse, stationary cursor, mapToGlobal`

Reference repository: **[zesis-shell/zesis](https://github.com/zesis-shell/zesis)**  
Cloned locally via `opensrc` to `~/.opensrc/repos/github.com/zesis-shell/zesis/main`.

This document records the architectural patterns, GPU techniques, and performance optimizations discovered in the Zesis shell that solve common Quickshell and Wayland performance bottlenecks.

---

## 1. Zero-Bandwidth 1D Texture & GPU Shaders

### The Problem
Rendering high-frequency procedural graphics (e.g. 60 FPS audio visualisers or wave graphs) using QML's HTML5-style `<Canvas>` executes software rasterization on the single-threaded QML GUI thread. Complex path math (`quadraticCurveTo`, `arc`, `fill`, `createLinearGradient`) on high-resolution screens (1440p / 4K) easily takes 10–25ms+ per frame, exhausting the 8ms budget and causing shell-wide visual stutter.

### The Zesis Architecture (`widgets/cava/`)
Instead of drawing shapes on the CPU, Zesis uploads raw numeric levels to the GPU as a 1-pixel-high grayscale texture and renders the visualiser entirely via a compiled GLSL fragment shader (`ShaderEffect` + `.qsb`).

#### 1.1 Zero-Allocation Stream Parser (`CavaService.qml`)
Raw stream data (e.g., CAVA semicolon-separated ASCII numbers: `"12;0;340;...;5;"`) arrives 60 times per second. Standard JavaScript `line.split(';').map(Number)` generates hundreds of transient heap objects per second, thrashing the V4 engine garbage collector.

Zesis uses an in-place character-code state machine mutating a preallocated scratch array:

```javascript
function parseInto(line, out) {
    let count = 0, acc = 0, has = false;
    const len = line.length;
    for (let i = 0; i < len; i++) {
        const c = line.charCodeAt(i);
        if (c >= 48 && c <= 57) { // '0'..'9'
            acc = acc * 10 + (c - 48);
            has = true;
        } else if (c === 59) { // ';'
            if (has) {
                out[count++] = acc;
                acc = 0;
                has = false;
            }
        }
    }
    if (has) out[count++] = acc;
    return count;
}
```

#### 1.2 Change-Gated Signal Suppression
If consecutive frames are identical (such as during audio silence or static tone), property assignment is skipped:

```javascript
function framesEqual(a, b) {
    if (a.length !== b.length) return false;
    for (let i = 0; i < a.length; i++) {
        if (Math.abs(a[i] - b[i]) > 0.002) return false;
    }
    return true;
}

if (!framesEqual(root.cavaData, next)) {
    root.cavaData = next; // Fires QML bindings only when sound actually changes
}
```

#### 1.3 1-Pixel Texture Upload (`CavaGpuVisualiser.qml`)
A tiny 1-pixel-high Canvas renders the bar values into an offscreen FramebufferObject. CPU cost is `<0.02ms` for 60–100 bars:

```qml
Canvas {
    id: dataCanvas
    width: Math.max(1, root.bars.length)
    height: 1
    visible: false
    renderTarget: Canvas.FramebufferObject
    renderStrategy: Canvas.Cooperative

    // Pre-allocated 256-entry Qt.rgba table avoids color object allocations in onPaint
    readonly property var greys: {
        const g = new Array(256);
        for (let i = 0; i < 256; i++) {
            const f = i / 255;
            g[i] = Qt.rgba(f, f, f, 1);
        }
        return g;
    }

    onPaint: {
        const ctx = getContext("2d");
        const bars = root.bars;
        const n = bars.length;
        const g = dataCanvas.greys;
        for (let i = 0; i < n; i++) {
            const b = bars[i];
            const v = b <= 0 ? 0 : b >= 1 ? 255 : (b * 255) | 0;
            ctx.fillStyle = g[v];
            ctx.fillRect(i, 0, 1, 1);
        }
        dataTexSource.scheduleUpdate();
    }
}

ShaderEffectSource {
    id: dataTexSource
    sourceItem: dataCanvas
    hideSource: true
    smooth: false
    live: false // Crucial: never poll automatically; only re-renders on scheduleUpdate()
}

ShaderEffect {
    anchors.fill: parent
    property variant dataTex: dataTexSource
    fragmentShader: Qt.resolvedUrl("cavashader/cava.qsb")
}
```

#### 1.4 Procedural Fragment Shader (`cava.frag`)
- **Continuous Mountain Wave:** Evaluates a **Catmull-Rom cubic spline** directly on the GPU across neighboring bar samples. Anti-aliased crest strokes and vertical gradients are calculated analytically using `fwidth()` and `smoothstep()`.
- **Discrete Bars:** Calculates grid pitch, cell indices, and pill capsules analytically in a single pass with zero geometry vertices.

---

## 2. Window Downsizing to 1×1 to Reclaim VRAM (`wantsMinimalSize`)

### The Problem
On Wayland, every active `PanelWindow` retains GPU swapchain framebuffers matching its allocated dimensions (e.g. 1920×200 or 2560×1440). Even when the surface has `opacity: 0` or its content is hidden, the compositor and GPU maintain the full-sized surface texture buffers in VRAM, consuming memory and compositor damage-tracking cycles.

### The Zesis Solution (`widgets/desktop/DesktopWidget.qml` & `widgets/cava/CavaVisualiser.qml`)
When a widget auto-hides or goes silent, it reports `wantsMinimalSize: true` once its fade-out animation stops. The parent `PanelWindow` immediately shrinks its size to `1×1`:

```qml
// Child widget (e.g. CavaVisualiser.qml)
property bool autoHidden: true
property bool loadersActive: false
readonly property bool wantsMinimalSize: autoHidden && !loadersActive

// Parent PanelWindow / DesktopWidget host
readonly property bool wantsMinimalSize: contentLoader.item?.wantsMinimalSize ?? false

implicitWidth: wantsMinimalSize ? 1 : contentLoader.implicitWidth
implicitHeight: wantsMinimalSize ? 1 : contentLoader.implicitHeight
```

### Why It Works
1. When `wantsMinimalSize` is active, the Wayland compositor downsizes the layer-shell surface to a single pixel.
2. The GPU framebuffer drops from megabytes down to bytes.
3. Compositor damage-tracking overhead is reduced to zero.
4. When activity returns (e.g. audio starts playing), `wantsMinimalSize` becomes `false`, the surface restores its target size, and content fades in seamlessly.

---

## 3. Stationary Cursor Filtering in Animated Lists (`mapToGlobal`)

### The Problem
When navigating lists via keyboard arrow keys (such as in an Alt-Tab App Switcher, Launcher search results, or Hub navigation), list items translate *underneath* a stationary mouse cursor.

Standard QML `MouseArea.onPositionChanged` or `onEntered` events fire on every delegate that slides under the cursor, causing the mouse hover handler to fight the keyboard selection and jerk focus back and forth.

### The Zesis Solution (`widgets/appswitcher/AppSwitcher.qml`)
Before acting on mouse position events, Zesis transforms the local mouse coordinates to global screen coordinates (`mapToGlobal`). If the cursor's global coordinates have not changed, the event was caused by the item moving under the cursor, not the user moving the physical mouse:

```qml
MouseArea {
    anchors.fill: parent
    hoverEnabled: true

    onPositionChanged: {
        const globalPos = mapToGlobal(mouseX, mouseY);
        if (globalPos.x === root.lastCursorPos.x && globalPos.y === root.lastCursorPos.y)
            return; // Mouse physically stayed still; ignore animation slide-under!

        root.lastCursorPos = globalPos;
        selectionModel.selectedIndex = delegateItem.index;
    }
}
```

---

## 4. Scoped / On-Demand Hardware Daemon Polling

### The Problem
Background system monitors often poll every metric (CPU, RAM, GPU, Disks, Network, and process lists) on every tick regardless of whether the user is looking at the panel or which tab is active. Repeatedly parsing `ps`, `nvidia-smi`, or multiple kernel tables on fixed timers compounds main-thread latency.

### The Zesis Solution (`widgets/sysmon/SysMonService.qml`)
Zesis pairs with a persistent lightweight C daemon (`athroisma`) over stdin/stdout. The QML service dynamically formats query tokens requesting *only* the metrics currently required by the active UI tab:

```javascript
function sendRequest() {
    const tokens = ["cpu"];
    if (root.wantMem) tokens.push("mem");
    if (root.wantGpu) tokens.push("gpu");
    if (root.wantDisk) tokens.push("disk");
    if (root.wantNet) tokens.push("net");
    if (root.wantProcs) {
        tokens.push("procs");
        if (root.filterZero) tokens.push("nozero");
        tokens.push("limit", String(root.procLimit));
    }
    daemonProc.write("now " + tokens.join(" ") + "\n");
}
```

When the panel is closed, polling is suspended entirely. When open, only the visible tab's metrics are queried.

---

## 5. Native Wayland Circular Input Clipping (`RegionShape.Ellipse`)

### The Problem
Non-rectangular floating widgets (such as circular radial dials, disc media visualisers, or round popups) usually require rectangular bounding boxes. Transparent corner pixels remain clickable, creating invisible dead zones that capture clicks meant for windows underneath.

### The Zesis Solution (`widgets/workspaceindicator/WorkspaceIndicator.qml`)
Quickshell Wayland supports `RegionShape.Ellipse` on `Region`. Instead of calculating complicated polygon masks or relying on XOR tricks, circular panels configure their input mask natively:

```qml
mask: Region {
    shape: RegionShape.Ellipse
    x: visualDisc.x
    y: visualDisc.y
    width: visualDisc.radius * 2
    height: visualDisc.radius * 2
}
```

This passes a true elliptical input mask to the Wayland compositor, allowing clicks outside the circular boundary to pass through to desktop windows without CPU overhead.

---

## 6. Layout Sizing Rules & Avoiding Cyclic Binding Loops

From Zesis's internal developer guide (`docs/qml-patterns.md`):

1. **Strict separation of `implicitWidth` and visibility:**  
   Never condition an item's `implicitWidth` on runtime visibility or compact flags that evaluate parent container width (e.g. `implicitWidth: parent.width < 400 ? 50 : 120`). This causes circular binding loops that QML breaks by freezing values.
2. **Explicit sizing over deep `Layout` attachments:**  
   In deep component trees, prefer direct width/height bindings over cascading `Layout.preferredWidth` and `Layout.fillWidth` properties. Attached layout properties force multi-pass geometry negotiations across the entire container on every resize.

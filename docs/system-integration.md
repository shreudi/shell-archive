## System Integration Patterns

How Matushell connects to system services and external tools. Covers the integration priority ladder, when each approach is appropriate, and concrete implementation patterns for common features.

### When to read this doc

- Adding a new service or system integration
- Deciding between Quickshell API, Process calls, JS logic, or shaders for a feature
- Understanding why existing services use Process-based approaches instead of native APIs
- Implementing visual effects, animations, or external tool integrations
- Evaluating whether a feature needs C++ or can be done in QML/JS

---

### 1. Integration priority ladder

When connecting to any system service or external tool, follow this priority order:

```
1. Quickshell API    — first try, but be aware of stability gaps
2. Process + StdioCollector  — reliable fallback, used for most Matushell services
3. JavaScript logic  — JSON parsing, math, data transformation within QML
4. C++ / native      — last resort, generally unnecessary in practice
```

**Why API is not always the answer:** Quickshell's built-in service APIs (Pipewire, Bluetooth, etc.) are the cleanest integration path when they work, but some are incomplete, buggy, or lack features needed for a production shell. When an API misbehaves, fall back to `Quickshell.Io.Process` — it is stable, well-tested, and used throughout Matushell as the primary integration method.

**Example — Bluetooth service** (`Services/MatusBluetoothService.qml`): Uses `Quickshell.Bluetooth` API for adapter enumeration and device listing (works reliably), but shells out to `bluetoothctl` via Process for connection state tracking (more reliable than the API for that specific task). This hybrid approach is the recommended pattern.

---

### 2. Quickshell built-in services

Quickshell provides native QML bindings for several system services. These should be your first attempt:

| Service | Import | What it provides | Stability |
|---------|--------|-----------------|-----------|
| Audio (Pipewire) | `Quickshell.Services.Pipewire` | Nodes, volumes, mute state, default sink/source | API works but Matushell uses `pactl`/`wpctl` via Process for reliability |
| Bluetooth | `Quickshell.Bluetooth` | Adapters, devices, pairing, connecting | Adapter/device listing works well; connection state may need `bluetoothctl` supplement |
| Hyprland | `Quickshell.Hyprland` | Workspaces, windows, monitors, dispatchers | Used directly for workspace bar widgets |
| IPC | `Quickshell.Io.IpcHandler` | Inter-process communication, `qs ipc` commands | Stable, good for external scripting |
| Process | `Quickshell.Io` | `Process`, `StdioCollector` for subprocess management | Extremely stable, workhorse of the shell |

**Pattern — check the API first, fall back to Process:**

```qml
// Try the API
import Quickshell.Bluetooth

readonly property var adapter: Bluetooth.defaultAdapter
readonly property bool available: adapter !== null

// Supplement with Process where the API is insufficient
Process {
    id: btConnectProc
    command: ["bluetoothctl", "connect", targetAddress]
    running: false
}
```

---

### 3. Process-based integration

The most reliable and widely used integration pattern in Matushell. `Quickshell.Io.Process` runs external commands; `StdioCollector` captures their stdout.

**Basic pattern — read and parse:**

```qml
import Quickshell.Io

Process {
    id: volProc
    command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@"]
    running: false

    stdout: StdioCollector {
        onStreamFinished: {
            // 'this.text' contains full stdout
            var match = this.text.match(/Volume: ([\d.]+)/);
            if (match) volume = Math.round(parseFloat(match[1]) * 100);
        }
    }
}
```

**One-shot command (fire and forget):**

```qml
// Launch an external tool without capturing output
Quickshell.execDetached(["fuzzel", "--no-fuzzy-match"])
```

**Polling with a Timer:**

```qml
Timer {
    interval: 2000
    running: true
    repeat: true
    onTriggered: cpuProc.running = true
}

Process {
    id: cpuProc
    command: ["sh", "-c", "top -bn1 | grep 'Cpu(s)' | awk '{print $2}'"]
    running: false

    stdout: StdioCollector {
        onStreamFinished: cpuUsage = parseFloat(this.text.trim())
    }
}
```

**All Matushell services that use this pattern:**

| Service | External commands | Why not API |
|---------|------------------|-------------|
| MatusAudioService | `pactl`, `wpctl` | Pipewire API can be unreliable for volume/mute state |
| MatusDisplayService | `brightnessctl`, `ddcutil` | No QS API for display brightness |
| MatusNetworkService | `nmcli` | More feature-complete than any QS network API |
| MatusBluetoothService | `bluetoothctl` (supplement) | API good for listing, Process for connection state |
| MatusWeatherService | `curl` + `python3` (JSON pipeline) | No QS weather API; shell pipeline is simpler |
| MatusCpuService | `top` / `/proc/stat` | No QS CPU monitoring API |
| MatusMemoryService | `free` / `/proc/meminfo` | No QS memory monitoring API |
| MatusNightLightService | `wlsunset`, `hyprshade` | No QS API for night light / gamma |
| MatusIdleService | `IdleInhibitor` + `IdleMonitor` (QS Wayland API), `Hyprland.dispatch` (DPMS), `systemctl` (suspend) | Hybrid: native Wayland protocols for idle detection/inhibition, Hyprland dispatch for DPMS, Process for suspend |

---

### 4. JavaScript in QML

QML has a built-in JavaScript engine. Use it for:

- **JSON parsing** from Process output
- **Data transformation** (filtering, mapping, sorting collections)
- **Complex math** (averages, percentages, interpolation)
- **String parsing** (regex matching, splitting command output)

**JSON parsing from a process:**

```qml
Process {
    id: matugenProc
    command: ["matugen", "image", imagePath, "--json", "ture"]
    running: false

    stdout: StdioCollector {
        onStreamFinished: {
            var colors = JSON.parse(this.text);
            themeColor = colors.colors.primary;
        }
    }
}
```

**Functions for reusable logic:**

```qml
function getIcon(weatherCode) {
    var c = parseInt(weatherCode);
    if (c === 113) return "wb_sunny";
    if (c === 116) return "wb_cloudy";
    return "cloud";
}
```

**Sorting and filtering:**

```qml
readonly property var pairedDevices: adapter.devices.values.filter(dev => {
    return dev.address in pairedAddresses;
}).sort((a, b) => a.name.localeCompare(b.name));
```

**Important notes:**
- JS in QML is reactive — if a function depends on a property, re-evaluating the property re-runs dependent expressions automatically.
- Import external JS files with `import "myfile.js" as MyFile` for complex logic you want to separate from QML.
- `JSON.parse()` works directly in QML property bindings — no need for a separate JS file for simple parsing.

---

### 5. Feature implementation patterns

#### 5.1 Audio visualizer

**Approach:** Run `cava` in JSON/raw output mode via Process, parse the frequency data with JS, render bars in QML.

```qml
Process {
    id: cavaProc
    command: ["cava", "-p", "/path/to/cava-config.json"]
    // cava config should set output method to raw or JSON
    running: true  // continuous stream

    stdout: StdioCollector {
        onStreamFinished: { /* restart if needed */ }
    }
}
```

**Notes:**
- Cava's raw output mode writes binary frequency data to stdout — parse the byte stream in JS to get bar heights.
- This is one of the few cases where a C++ extension could be justified (direct PipeWire audio capture), but cava + Process is simpler and sufficient.
- Consider frame rate — polling too often wastes CPU. Match the visual update rate (30-60fps is enough).

#### 5.2 App launcher and file search

**Approach:** Offload entirely to `fuzzel` (or `rofi`, `wofi`). Launch via `execDetached`.

```qml
function launchFuzzel() {
    Quickshell.execDetached(["fuzzel"]);
}
```

**Why not build in QML:** Fuzzel/rofi are mature, fast, and handle fuzzy matching, desktop file parsing, and keyboard navigation out of the box. Building an equivalent in QML is a significant effort with little payoff. If a custom UI is needed later, fuzzel can be styled or replaced incrementally.

#### 5.3 Clipboard management

**Approach:** Use an existing clipboard manager (e.g., `cliphist`, `copyq`). Interact via Process.

```qml
Process {
    id: clipHistProc
    command: ["cliphist", "list"]
    running: false

    stdout: StdioCollector {
        onStreamFinished: clipboardEntries = this.text.trim().split("\n")
    }
}
```

**Notes:**
- Quickshell provides `Quickshell.clipboardText` but it's limited — empty unless a QS window is focused. Not suitable for a full clipboard manager.
- `cliphist` + `wl-clipboard` is the standard Hyprland clipboard stack. Use it directly.

#### 5.4 Color picker (hyprpicker)

**Approach:** Launch `hyprpicker` via Process, capture the hex color from stdout. Optional: show a QML notification/preview with the picked color.

```qml
Process {
    id: pickerProc
    command: ["hyprpicker", "-a"]  // -a auto-copies to clipboard
    running: false

    stdout: StdioCollector {
        onStreamFinished: {
            var color = this.text.trim();
            // Display in QML or copy to clipboard
        }
    }
}
```

**Enhancement:** Add a QML overlay or OSD that shows the picked color with a preview swatch. The heavy lifting (picking the pixel) is done by hyprpicker; QML handles the UI.

#### 5.5 Theme generation (matugen)

**Approach:** Two parts — call `matugen` via Process, parse the JSON output with JS.

```qml
Process {
    id: matugenProc
    command: ["matugen", "image", wallpaperPath, "--json", "ture"]
    running: false

    stdout: StdioCollector {
        onStreamFinished: {
            var result = JSON.parse(this.text);
            // Apply colors to Theming singleton
        }
    }
}
```

**Notes:**
- The `--json` flag makes output parsing trivial with `JSON.parse()`.
- JS parsing could be a separate `.js` file for complex color manipulation, but `JSON.parse()` in a QML signal handler is usually enough.
- This is a textbook example of the Process + JS pattern.

#### 5.6 Custom blurs and effects

**Two levels of blur/effects, each with a different tool:**

**Compositor-level blur (shell panels, bar):**
Handled by Hyprland layer rules. Defined in `dots/hypr/conf/rules-matus.conf` targeting `^matushell:.*` namespaces. No QML code needed — the compositor blurs behind the transparent panel surface.

Quickshell also provides `BackgroundEffect` for compositor-level blur on individual windows (requires `ext-background-effect-v1` protocol support):

```qml
PanelWindow {
    color: "#80000000"
    BackgroundEffect.blurRegion: Region { item: root.contentItem }
}
```

**The scrim + compositor blur pattern:**
All `matushell:*` PanelWindows get compositor blur from Hyprland. To create frosted/frosted-glass backgrounds within panels, use a semi-transparent `scrim` color — the compositor handles the actual blurring. This is the standard pattern for overlays, modals, and status bars inside panels:

```qml
// Full-panel scrim (Settings, WifiPasswordPopup)
Rectangle {
    color: Theming.withAlpha(Theming.scrim, 0.5)  // compositor blurs behind this
}

// Inline status bar with frosted effect (NetworkDetail, BluetoothDetail)
Rectangle {
    color: Theming.withAlpha(Theming.scrim, 0.4)  // works because parent panel has compositor blur
}
```

Key points:
- The `PanelWindow` itself must have `color: "transparent"` for the compositor to blur through
- `Theming.withAlpha(Theming.scrim, opacity)` controls how much of the blur shows through
- This only works on `PanelWindow` surfaces — regular `Item`/`Rectangle` children inherit the compositor blur from their panel
- Do NOT use GLSL shaders for blur — compositor blur is hardware-accelerated, higher quality, and free

**Component-level effects (button hover, ripple, custom overlays):**
Use GLSL fragment shaders. Matushell already uses this pattern for the ripple effect.

Workflow:
1. Write a GLSL fragment shader in `Shaders/frag/` (e.g., `ripple.frag`)
2. Compile to `.qsb` with `qsb` tool, output to `Shaders/qsb/`
3. Apply via `ShaderEffect` in QML:

```qml
ShaderEffect {
    fragmentShader: "qrc:/Shaders/qsb/ripple.frag.qsb"
    // Pass uniforms for the effect
    property real rippleRadius: 0
    property real rippleOpacity: 0
    property color rippleCol: Theme.accent
}
```

**When to use which:**
- Compositor blur (`scrim` + Hyprland rules) for any frosted/transparent background within panels
- GLSL fragment shaders for per-component visual effects (ripple, glow, hover highlight) — NOT for blur

#### 5.7 Custom animations

**Strictly use QML's animation engine.** No shaders, no C++, no external tools needed.

QML provides a full animation system:
- `Behavior on property` — automatic animation on property changes
- `NumberAnimation`, `ColorAnimation`, `SequentialAnimation`, `ParallelAnimation` — explicit control
- Easing curves — `Easing.curve` with bezier curves for custom feel
- `PropertyAction` — instant property set within an animation sequence

Matushell wraps common patterns in shared components:
- `MatusPanelAnimation` — panel open/close animation state
- `MatusDetailHost` — expandable detail panel with animated height
- All tokens defined in `Core/Theming.qml` (see `docs/global-animation.md`)

**Example — animated toggle:**

```qml
Rectangle {
    property bool toggled: false
    color: toggled ? Theme.accent : Theme.surfaceVariant

    Behavior on color { ColorAnimation { duration: Theming.plainDurationShort3 } }
    Behavior on x { NumberAnimation { duration: Theming.plainDurationShort3; easing.type: Easing.OutCubic } }
}
```

**Key rules (see `docs/global-animation.md`):**
- Always use `Theming` animation tokens — never hardcode durations or curves
- Only one `Behavior` per animated property chain; let bindings propagate
- Use `Easing.OutCubic` for most micro-interactions, overshoot curves for panel-level transitions

---

### 6. Quick-reference decision table

| "I want to..." | Use this |
|---|---|
| Read audio volume/mute state | `Quickshell.Io.Process` → `pactl`/`wpctl` |
| List bluetooth devices | `Quickshell.Bluetooth` API |
| Track bluetooth connection state | `Quickshell.Io.Process` → `bluetoothctl` |
| Read Hyprland workspaces | `Quickshell.Hyprland` API |
| Run a CLI tool and capture output | `Process` + `StdioCollector` |
| Launch an app (no output needed) | `Quickshell.execDetached()` |
| Parse JSON from a command | `StdioCollector.onStreamFinished` → `JSON.parse()` |
| Add a blur behind a panel | Hyprland layer rules or `BackgroundEffect` |
| Add a glow/ripple/hover effect | GLSL fragment shader (`Shaders/frag/`) |
| Animate a property change | QML `Behavior` + `Theming` animation tokens |
| Monitor CPU/memory usage | `Process` → `top`/`free` or read `/proc` |
| Change display brightness | `Process` → `brightnessctl` or `ddcutil` |
| Build an app launcher | `execDetached` → `fuzzel` |
| Manage clipboard history | `Process` → `cliphist` |
| Pick a screen color | `Process` → `hyprpicker` |
| Generate theme from wallpaper | `Process` → `matugen` + JS `JSON.parse()` |
| Visualize audio frequencies | `Process` → `cava` + JS parsing + QML canvas |
| Prevent screen idle/sleep | `Quickshell.Wayland.IdleInhibitor` + `IdleMonitor` (native Wayland protocol) |
| Turn screen off on idle | `IdleMonitor` → `Hyprland.dispatch("dpms off/on")` |
| Auto-suspend on idle | `IdleMonitor` → `Process` → `systemctl suspend` |

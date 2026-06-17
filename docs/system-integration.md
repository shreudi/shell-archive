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
1. Quickshell API    — first try (Pipewire, Bluetooth, Hyprland, IdleMonitor, etc.)
2. FileView          — for file-based data (/proc/*, /sys/*, config files)
3. Process           — reliable fallback for CLI tools (nmcli, bluetoothctl, ddcutil)
4. JavaScript logic  — JSON parsing, math, data transformation
5. C++ / native      — last resort, generally unnecessary in practice
```

**Why API-first matters:** Every Process spawn is a `fork+exec` system call that stalls the QML main thread. Quickshell's built-in APIs provide reactive properties that update automatically — zero polling, zero subprocesses. Before adding any `Process` + `Timer` polling pattern, check if a Quickshell API exists for the data you need. See **`docs/performance.md`** section 3 for the full list of available APIs.

**Example — Audio service** (`Services/MatusAudioService.qml`): Previously polled `wpctl` via Process every 3 seconds. Now uses `Pipewire` + `PwObjectTracker` for reactive volume/mute properties — zero Process spawns, instant response to changes.

**Example — Display service** (`Services/MatusDisplayService.qml`): Three-tier fallback backend — `asdbctl` (Apple Studio Display), `ddcutil` (DDC/CI external monitors), `brightnessctl` (laptop/internal backlights). Detection runs sequentially at startup: asdbctl → ddcutil → backlight. All backends use optimistic local updates after writes — never polls. The backlight backend uses `FileView` with `watchChanges: true` (inotify) instead of a polling timer. External monitor backends (asdbctl, ddcutil) read once at startup only. All writes use `Quickshell.execDetached()` (fire-and-forget). DDC writes are rate-limited to 500ms to coalesce rapid slider/scroll events.

**Example — Bluetooth service** (`Services/MatusBluetoothService.qml`): Uses `Quickshell.Bluetooth` API for adapter enumeration and device listing (works reliably), but shells out to `bluetoothctl` via Process for connection state tracking (more reliable than the API for that specific task). This hybrid approach is the recommended pattern.

---

### 2. Quickshell built-in services

Quickshell provides native QML bindings for several system services. These should be your first attempt:

| Service | Import | What it provides | Stability |
|---------|--------|-----------------|-----------|
| Audio (Pipewire) | `Quickshell.Services.Pipewire` | Nodes, volumes, mute state, default sink/source, `PwObjectTracker` for bound properties | Stable — used directly in MatusAudioService via `PwObjectTracker` |
| Bluetooth | `Quickshell.Bluetooth` | Adapters, devices, pairing, connecting | Adapter/device listing works well; connection state may need `bluetoothctl` supplement |
| Hyprland | `Quickshell.Hyprland` | Workspaces, windows, monitors, dispatchers | Used directly for workspace bar widgets |
| SystemClock | `Quickshell` (top-level) | Reactive `date` property, auto-updates at Seconds/Minutes/Hours precision | Stable — used in Clock and DateWidget bar widgets. Use `Qt.formatTime()`/`Qt.formatDate()` for formatting |
| IPC | `Quickshell.Io.IpcHandler` | Inter-process communication, `qs ipc` commands | Stable, good for external scripting |
| Process | `Quickshell.Io` | `Process`, `StdioCollector` for subprocess management | Extremely stable, workhorse of the shell |
| Idle | `Quickshell.Wayland` | `IdleMonitor`, `IdleInhibitor` — native Wayland protocols | Stable — **See `docs/quickshell-api-gotchas.md` for runtime update bugs** |
| UPower | `Quickshell.Services.UPower` | `UPower` singleton with `displayDevice` (battery summary), `devices` (per-battery details), `UPowerDeviceState` enum. Properties: `percentage`, `state`, `timeToFull`/`timeToEmpty`, `isLaptopBattery`, `healthPercentage`, `healthSupported` | Stable — used in MatusBatteryService |

**Pattern — check the API first, fall back to Process:**

```qml
// Example: Pipewire API for audio (preferred over wpctl Process polling)
import Quickshell.Services.Pipewire

// Bind the default sink and source so their audio properties are available
PwObjectTracker {
    objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(n => n !== null)
}

// React to volume changes via Connections — zero Process spawns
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

// Example: Bluetooth API for listing, Process for connection state
import Quickshell.Bluetooth

readonly property var adapter: Bluetooth.defaultAdapter
readonly property bool available: adapter !== null

Process {
    id: btConnectProc
    command: ["bluetoothctl", "connect", targetAddress]
    running: false
}
```

---

### 3. Process-based integration

The most reliable and widely used integration pattern in Matushell. `Quickshell.Io.Process` runs external commands; `StdioCollector` captures their stdout.

**Performance note:** Process spawns are `fork+exec` — expensive if overused. For reading files that update in-place (e.g., `/proc/meminfo`), prefer `FileView` with `watchChanges` over polling `cat` in a Process. See **`docs/performance.md`** for full optimization guidelines.

**Basic pattern — read and parse:**

```qml
import Quickshell.Io

Process {
    id: networkProc
    command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "dev", "status"]
    running: false

    stdout: StdioCollector {
        onStreamFinished: {
            // 'this.text' contains full stdout
            var lines = this.text.trim().split("\n");
            for (var i = 0; i < lines.length; i++) {
                var parts = lines[i].split(":");
                // parse device type, state, connection
            }
        }
    }
}
```

**One-shot command (fire and forget):**

```qml
// Launch an external tool without capturing output
Quickshell.execDetached(["fuzzel", "--no-fuzzy-match"])
```

**Polling with FileView (preferred over Process for file reads):**

```qml
import Quickshell.Io

FileView {
    path: "/proc/stat"
    onLoaded: {
        var line = text().split("\n")[0];
        var p = line.trim().split(/\s+/);
        // parse CPU usage from /proc/stat
    }
}

Timer {
    interval: 2000
    running: true
    repeat: true
    onTriggered: statFile.reload()
}
```

**Display brightness — 3-tier fallback (MatusDisplayService):**

```qml
// Detection runs sequentially at startup: asdbctl → ddcutil → backlight
// Step 1: Try asdbctl (Apple Studio Display via USB HID)
Process {
    id: asdbDetectProc
    command: ["sh", "-c", "asdbctl get"]
    stdout: StdioCollector {
        onStreamFinished: {
            if (text.trim().length > 0) {
                // Studio Display found — use asdbctl backend
                root.brightness = Math.round(parseInt(text) * 100 / 101);
            } else {
                ddcDetectProc.running = true; // Fall through to step 2
            }
        }
    }
}

// Step 2: Try ddcutil (external DDC/CI monitors)
// ddcutil detect --brief maps I2C bus to DRM connector
Process {
    id: ddcDetectProc
    command: ["ddcutil", "detect", "--brief"]
    stdout: StdioCollector {
        onStreamFinished: {
            // Parse I2C bus number, read initial brightness
            // Falls through to step 3 if no DDC monitors found
        }
    }
}

// Step 3: Try backlight (FileView with inotify — zero polling)
FileView {
    path: "/sys/class/backlight/" + device + "/brightness"
    watchChanges: true  // inotify — zero-cost, no timer
    onFileChanged: reload()
    onLoaded: { root.brightness = Math.round(parseInt(text()) / max * 100); }
}

// Writes: all backends use fire-and-forget + optimistic local updates
function setBrightness(percent) {
    root.brightness = percent;  // Optimistic update
    if (backend === "asdbctl")
        Quickshell.execDetached(["asdbctl", "set", String(percent)]);
    else if (backend === "ddcutil")
        Quickshell.execDetached(["ddcutil", "-b", bus, "setvcp", "10", String(percent)]);
    else if (backend === "backlight")
        Quickshell.execDetached(["brightnessctl", "s", percent + "%"]);
    // Do NOT read back after write — trust the optimistic update
}
```

**All Matushell services that use this pattern:**

| Service | External commands | Why not API |
|---------|------------------|-------------|
| MatusAudioService | None (uses Pipewire API) | Previously used `wpctl`; now uses `PwObjectTracker` for reactive volume/mute properties |
| MatusDisplayService | `asdbctl` (Apple Studio Display), `ddcutil` (DDC/CI monitors), `brightnessctl` (laptop backlights) | No QS API for display brightness; 3-tier fallback: asdbctl → ddcutil → backlight; FileView with `watchChanges` for backlight, startup-only reads + optimistic writes for asdbctl/ddcutil |
| MatusNetworkService | `nmcli` | More feature-complete than any QS network API |
| MatusBluetoothService | `bluetoothctl` (supplement) | API good for listing, Process for connection state |
| MatusWeatherService | `curl` + `python3` (JSON pipeline) | No QS weather API; shell pipeline is simpler |
| MatusCpuService | None (uses FileView on `/proc/stat`) | No QS CPU monitoring API; FileView is zero-cost |
| MatusMemoryService | None (uses FileView on `/proc/meminfo`) | No QS memory monitoring API; FileView is zero-cost |
| MatusNightLightService | `hyprsunset` (long-running process) | No QS API for night light / gamma |
| MatusIdleService | `IdleInhibitor` + `IdleMonitor` (QS Wayland API), `Hyprland.dispatch` (DPMS), `systemctl` (suspend) | Hybrid: native Wayland protocols for idle detection/inhibition, Hyprland dispatch for DPMS, Process for suspend |
| MatusBatteryService | None (uses Quickshell UPower API) | Quickshell `Services.UPower` provides reactive `displayDevice` with `percentage`, `state`, `timeToFull`/`timeToEmpty`, and per-device `healthPercentage` via `UPower.devices`. No Process spawns. See `Services/MatusBatteryService.qml` |
| MatusPowerProfileService | `busctl` (D-Bus), `cpupower` (sysfs) | 2-tier fallback: D-Bus `org.freedesktop.UPower.PowerProfiles` → `net.hadess.PowerProfiles`, then sysfs `cpufreq` governors via `pkexec cpupower`. D-Bus monitor via `gdbus monitor` for live profile changes; sysfs uses `FileView` with `watchChanges` for governor detection. No polling timers. See `Services/MatusPowerProfileService.qml` |
| MatusMprisService | None (uses Quickshell Mpris API) | Native `Quickshell.Services.Mpris` provides player tracking and playback control with zero subprocesses |
| MatusLyricsService | `curl`, `find` | Scans for local `.lrc` files via `find`, queries NetEase API via `curl`, and parses content asynchronously using pure JS |
| ClipboardView (Launcher) | `cliphist`, `wl-copy` | `Quickshell.clipboardText` is limited (empty unless QS window focused); `cliphist` + `wl-clipboard` is the standard Hyprland clipboard stack |
| CalculatorView (Launcher) | `qalc` (`libqalculate`), `wl-copy` | No QS API for math evaluation; `qalc -t` via Process with 300ms debounce for live-as-you-type evaluation. Copy result to clipboard on Enter |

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

Common feature implementation patterns using the integration methods above. Each pattern shows the recommended approach (API, Process, JS, or combination).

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

**Approach:** Built-in custom QML launcher using `Quickshell.DesktopEntries` API for application listing, combined with an integrated clipboard manager mode.

**Key components:**
- `Modules/Drawers/Drawers.qml`: GlobalShortcut handlers for toggling launcher and clipboard manager. Lazy-loads the Launcher component via Loader.
- `Modules/Launcher/Launcher.qml`: PanelWindow with hugging shape, panel height animation, and keyboard focus management. Handles open/close/toggle/toggleClipboard entry points.
- `Modules/Launcher/LauncherContent.qml`: Main content surface with search field, app list view, command prefix system (`>clipboard`), and Loader-hosted ClipboardView.

**Command prefix system:**
- Type `>cl` and press Enter to switch to clipboard mode
- Type `>calc 2+2` or `>calculator 2+2` to directly enter calculator mode with an expression
- Type `>` for command suggestions (clipboard, calculator)
- Escape in command/clipboard/calculator modes returns to apps mode

**Keyboard shortcuts:**
- Up/Down: Navigate entries (apps, commands, or clipboard)
- Enter: Launch selected app, activate command, copy clipboard entry, or copy calculator result
- Escape: Close launcher or return to apps mode
- Right (in clipboard mode): Delete selected entry

**Integration notes:**
- Apps are listed via `DesktopEntries.applications.values` and filtered client-side with JS
- Clipboard manager is loaded as a sub-component via `clipboardLoader` with reactive filterText binding
- Calculator is loaded as a sub-component via `calculatorLoader` with reactive expression binding
- Both sub-components use the same Loader pattern: `active` controls lifecycle, `source:` for separate scope
- Panel height animates based on content.implicitHeight (from docs/panel-height-animation.md)

**Why not use fuzzel/rofi:** The built-in launcher provides a consistent Matushell UI/UX, integrates with the clipboard manager, and uses the same design tokens and animation system as the rest of the shell.

#### 5.3 Clipboard management

**Approach:** Built-in clipboard manager using `cliphist` for history storage and `wl-copy` (from wl-clipboard) for writing to the clipboard. Integrated as a mode within the Launcher, loaded via Loader.

**External dependencies:**
- `cliphist`: Wayland clipboard manager that stores clipboard history in a database
- `wl-copy`: Part of wl-clipboard, writes content to the Wayland clipboard

**Integration pattern:**
- `Modules/Launcher/ClipboardView.qml`: Main component that fetches, displays, filters, and manages clipboard entries
- Loaded by `LauncherContent.qml` via `clipboardLoader` (active property controls lifecycle)
- Filter text is reactively forwarded from searchField via `Qt.binding` (set in clipboardLoader.onLoaded)

**External commands used:**
- `cliphist list`: Lists all clipboard entries. Output format: `<id>\t<content>` or `<id>\t%%binary:<dimensions>:<mime>` for images.
- `cliphist decode <id> | wl-copy [-t <mime>]`: Decodes an entry from the history and copies it to the clipboard. For images, the MIME type is passed to wl-copy.
- `cliphist delete`: Deletes a specific entry from the history (via pipe from cliphist list output).
- `cliphist wipe`: Clears all clipboard history.

**Implementation details:**
- Entry parsing: `fetchProc` runs `cliphist list`, parses stdout line-by-line, extracting id, content, isImage flag, imageType, and dimensions.
- Image handling: Binary entries (prefixed with `%%binary:`) are decoded to temp files (`/tmp/matushell-clip-<id>.<ext>`) via `imageDecodeProc`. Decoding is lazy: only visible or near-visible images are decoded. On scroll, newly-visible images are queued.
- Temp file cleanup: `rm -f /tmp/matushell-clip-*` runs on component destruction, when `clearAll()` is called, and before decoding new images.
- Error handling: All three Processes (`fetchProc`, `actionProc`, `imageDecodeProc`) have `stderr: StdioCollector` and log non-zero exit codes via `MatusLogger.error()`.
- Keyboard shortcuts: Up/Down (navigate), Enter (copy to clipboard and close), Right (delete), Escape (return to apps mode).
- Search filtering: Text filtering only applies to text entries (not images), matches case-insensitively.

**Why not use Quickshell.clipboardText:**
- `Quickshell.clipboardText` is only populated when a Quickshell window has keyboard focus. This makes it unreliable for a full clipboard manager.
- The cliphist + wl-copy stack is the standard for Hyprland Wayland setups and works regardless of focus.

**Performance considerations:**
- Image decoding uses a single sequential queue (`imageDecodeProc`). Decoding happens one-at-a-time to avoid overwhelming the system.
- Lazy decoding: Only images in the visible viewport (plus a 2-row buffer) are decoded. As the user scrolls, newly-visible images are queued.
- Temporary image files are cleaned up on destruction and before new decodes to avoid accumulation.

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

> **Note:** All panel scrims have been temporarily removed during the bar overhaul (Settings, PowerMenu, WifiPasswordPopup, ConfirmActionPopup, and bar scrim overlay). The pattern below is retained as reference for future re-introduction. See `docs/bar.md` for the current bar architecture.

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
- Compositor blur (`scrim` + Hyprland rules) for any frosted/transparent background within panels *(pattern currently dormant — scrims removed pending bar overhaul)*
- GLSL fragment shaders for per-component visual effects (ripple, glow, hover highlight) — NOT for blur

#### 5.7 Custom animations

Matushell uses QML's animation engine exclusively — no shaders or C++ needed for motion.

All animation tokens and patterns are documented in `docs/global-animation.md`:
- Motion curve tokens (`motionCurve*`) for scheme-aware easing
- Plain duration tokens (`plainDuration*`) for non-spring timing
- Component-specific patterns (panel open/close, detail expansion, container transform)

Key rules:
- Always use `Theming` animation tokens — never hardcode durations or curves
- Only one `Behavior` per animated property chain; let bindings propagate
- For expand/collapse animations, use spatial curves for expand but effects curves for collapse (no overshoot below 0)

#### 5.8 OSD and media key architecture

**Problem:** On laptops with dedicated media keys, `XF86Audio*` keys are intercepted by both wireplumber (which changes volume directly via Pipewire) AND Hyprland (which would trigger a GlobalShortcut). This causes the volume to step twice per keypress (e.g. +10% instead of +5%). Brightness keys (`XF86MonBrightness*`) do NOT have this issue on most laptops — they are typically handled entirely by systemd-logind at the kernel level and never reach Hyprland.

**Solution — split approach by input type:**

**Audio — reactive OSD, no XF86Audio Hyprland binds:**
- XF86Audio keybinds are intentionally **omitted** from `binds-matus.conf` — wireplumber handles these keys natively and changes volume via Pipewire
- `Osd.qml` has a `Connections` block watching `MatusAudioService.outputVolume`/`outputMuted` — any Pipewire-driven change (from wireplumber, wpctl, pavucontrol, etc.) triggers the OSD reactively
- PC users without laptop media keys use `Super+up/down/m` binds which trigger `GlobalShortcut`s that change volume AND show OSD
- The reactive OSD also fires for GlobalShortcut-triggered changes, which is harmless (just restarts the 1.5s hide timer)

**Brightness — GlobalShortcut (proven to work, no double-fire):**
- Brightness keys work reliably through `GlobalShortcut` with no double-fire issue
- Both XF86MonBrightness and PC fallback binds (`Super+right/left`) use `GlobalShortcut`s that change brightness AND show OSD

**CC slider suppression:**
- Both `MatusAudioService` and `MatusDisplayService` expose a `suppressOsd()` function that sets `_osdSuppressed = true` with a 500ms auto-reset timer
- CC sliders call `suppressOsd()` before changing volume/brightness, preventing the OSD from showing when the user is already interacting with a visible control
- This suppression is checked in both the reactive Connections and does not affect keyboard-triggered OSD (GlobalShortcuts bypass it by calling `showOsd` directly)

**Startup suppression:**
- `Osd.qml` has `_suppressOsd: true` with a 2s timer — prevents false OSD popups when Pipewire and FileView report initial values during shell startup

```
Volume flow (laptop):
  XF86AudioRaiseVolume → wireplumber intercepts → Pipewire volume change →
  MatusAudioService.outputVolume updates → Osd Connections fires → OSD shows

Volume flow (PC):
  Super+up → Hyprland bind → GlobalShortcut → setOutputVolume() → OSD shows

Brightness flow (any):
  XF86MonBrightnessUp → Hyprland bind → GlobalShortcut → setBrightness() → OSD shows
```

---

### 6. Quick-reference decision table

| "I want to..." | Use this |
|---|---|
| Read audio volume/mute state | `Quickshell.Services.Pipewire` + `PwObjectTracker` (reactive properties, zero Process spawns) |
| Set audio volume/mute | `Pipewire.defaultAudioSink.audio.volume = value` (direct API write) |
| List bluetooth devices | `Quickshell.Bluetooth` API |
| Track bluetooth connection state | `Quickshell.Io.Process` → `bluetoothctl` |
| Read Hyprland workspaces | `Quickshell.Hyprland` API |
| Run a CLI tool and capture output | `Process` + `StdioCollector` |
| Launch an app (no output needed) | `Quickshell.execDetached()` |
| Parse JSON from a command | `StdioCollector.onStreamFinished` → `JSON.parse()` |
| Add a blur behind a panel | Hyprland layer rules or `BackgroundEffect` |
| Add a glow/ripple/hover effect | GLSL fragment shader (`Shaders/frag/`) |
| Animate a property change | QML `Behavior` + `Theming` animation tokens |
| Monitor CPU usage | `FileView` on `/proc/stat` + Timer (zero Process spawns) |
| Monitor memory usage | `FileView` on `/proc/meminfo` + Timer (zero Process spawns) |
| Read local backlight brightness | `FileView` on `/sys/class/backlight/*/brightness` with `watchChanges: true` (inotify, zero Timer, zero Process) |
| Read external monitor brightness (DDC/CI) | `Process` → `ddcutil getvcp` (startup only, never poll) |
| Read Apple Studio Display brightness | `Process` → `asdbctl get` (startup only, never poll) |
| Set display brightness | `Quickshell.execDetached()` — `asdbctl set` (Apple), `ddcutil setvcp` (DDC/CI), or `brightnessctl s` (backlight). Trust optimistic local updates |
| Display clock/date | `Quickshell.SystemClock` (reactive `date` property, use `Qt.formatTime()`/`Qt.formatDate()` for formatting) |
| Display timezone | `Qt.formatDateTime(systemClock.date, "t")` (derived from SystemClock) |
| Read current playing media/metadata | `Quickshell.Services.Mpris` (reactive properties, zero Process spawns) |
| Fetch and parse song lyrics | `Process` calling `curl`/`find` + JS parser |
| Evaluate math expressions | `Process` → `qalc -t` with 300ms debounce (integrated in Launcher calculator mode). `wl-copy` for result clipboard on Enter |
| Build an app launcher | `Quickshell.DesktopEntries` API + custom QML UI (see Modules/Launcher/) |
| Manage clipboard history | `Process` → `cliphist` + `wl-copy` (integrated in Launcher clipboard mode) |
| Pick a screen color | `Process` → `hyprpicker` |
| Generate theme from wallpaper | `Process` → `matugen` + JS `JSON.parse()` |
| Visualize audio frequencies | `Process` → `cava` + JS parsing + QML canvas |
| Prevent screen idle/sleep | `Quickshell.Wayland.IdleInhibitor` + `IdleMonitor` (native Wayland protocol) |
| Turn screen off on idle | `IdleMonitor` → `Hyprland.dispatch("dpms off/on")` |
| Auto-suspend on idle | `IdleMonitor` → `Process` → `systemctl suspend` |
| Read battery percentage/state | `Quickshell.Services.UPower.displayDevice` (reactive, zero Process) |
| Read battery health | `UPower.devices` → `healthPercentage` (per-device via QS UPower API) |
| Set power profile (D-Bus) | `Process` → `busctl set-property ... ActiveProfile` |
| Set CPU governor (sysfs fallback) | `Process` → `pkexec cpupower frequency-set -g <governor>` |
| Monitor power profile changes (D-Bus) | `Process` → `gdbus monitor` (`SplitParser` on stdout) |
| Monitor CPU governor changes (sysfs) | `FileView` on `scaling_governor` with `watchChanges: true` |

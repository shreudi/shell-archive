---
name: code-structure
description: Use when multiple modules duplicate the same system interaction or visual pattern, when deciding what belongs in Services vs Components vs module-local code, or when refactoring repeated logic across modules. Use when adding new features that share mechanics with existing ones.
---

# Code Structure Architecture

## Overview

**Three-layer separation with four-tier components:** Modules orchestrate domain rules (the "what/when"), Services centralize reusable operational mechanics (the "how"), and Components provide shared visual building blocks (the "look/feel"). Module-local components and widgets handle domain-specific UI that doesn't generalize.

This prevents duplicated code, inconsistent behavior, and bugs fixed in one module but not others.

## When to Use

- Multiple modules need the same system operation (volume control, network state, brightness)
- You're copy-pasting Process logic or property bindings between module files
- A bug fix in one module doesn't propagate to others doing the same thing
- Adding a new feature that shares mechanics with existing flows
- Deciding whether a component belongs in `Components/` or module-local `Components/`
- Deciding whether a system interaction belongs in `Services/` or inline in a module

**Don't use when:** Logic is truly module-specific and used by only one caller.

---

## Core Pattern

```
Core (Single Source of Truth)              Services (Shared Mechanics)
├── Theming — design tokens                ├── owns reactive state properties
├── MatusConfig — user settings            ├── owns Quickshell API / Process interactions
├── MatusLogger — structured logging       ├── owns command execution details
└── MatusDebounce — timer utility          ├── owns backend detection / fallback chains
                                           ├── owns health checks / readiness
                                           └── exposes functions + signals

Modules (Orchestration)                    Components (Shared Visuals)
├── owns UI layout and panel lifecycle     ├── owns visual rendering
├── owns user interaction handling         ├── accepts props, emits signals
├── owns business rules (when to show)     ├── NEVER accesses services directly
├── owns panel positioning / animation     └── Matus-prefixed, qs.Components import
├── reads service properties
└── calls service functions

Module-Local Code (Domain-Specific UI)
├── Sections — composed into module main layout (ConnectivitySection, QuickActions)
├── Module Components — shared within one module (AudioDeviceList, ConfirmActionPopup)
├── Module Widgets — detail panels loaded by MatusDetailHost (NetworkDetail, BluetoothDetail)
└── Plain-named (no Matus prefix), registered in module qmldir
```

**Rule of thumb:**
- "What this feature means for the user" → keep in Modules
- "How to do this system operation reliably" → move to Services
- "How should this look across all modules" → move to Components (global)
- "How should this look within this module" → keep in module-local Components/

---

## Quick Reference

| Design Principle | Do | Don't |
|---|---|---|
| Service shape | Composable functions + reactive properties | One giant service doing everything |
| Service inputs | Explicit params, structured returns | Hidden global state, cross-service coupling |
| Component shape | Props in, signals out | Components accessing services directly |
| Global vs local | Repeated across 3+ modules → global Component | Repeated within 1 module → module-local |
| Extraction trigger | Logic repeated across 2+ callers | Logic used once (over-abstraction) |
| Migration | Extract one block, replace one caller, verify, then migrate rest | Refactor everything at once |
| Domain logic | Keep panel lifecycle, animation, visibility rules in Modules | Let services drive UI state directly |

---

## Architecture Layers in Detail

### 1. Core (`Core/`) — `qs.Core` import

Global singletons that provide the foundation everything else builds on.

| Singleton | Responsibility | Key rule |
|---|---|---|
| `Theming` | Design tokens (colors, spacing, radius, fonts, animation curves) | Never hardcode visual values — always use tokens |
| `MatusConfig` | Persisted user settings via `JsonAdapter` | All config has defaults in `defaults` group |
| `MatusLogger` | Structured logging with tags (`"Aud"`, `"Net"`, `"BT"`) | Never use raw `console.log` |
| `MatusDebounce` | Simple restart-on-call timer | Use for input debouncing in sliders |

**Convention:** All Core types are `pragma Singleton`, registered in `Core/qmldir`.

### 2. Services (`Services/`) — `qs.Services` import or `import "../../Services" as MatusServices`

System service singletons that own all interaction with external tools and APIs. Each service is the **single source of truth** for its domain.

**Every service follows this structure:**

```
pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io          // Process, StdioCollector
import qs.Core                 // MatusLogger, MatusConfig

Item {
    id: root

    // 1. Public reactive properties (what modules read)
    property int brightness: 0
    property bool available: false

    // 2. Internal state (prefixed with _)
    property string _backend: "none"
    property bool _osdSuppressed: false

    // 3. Public action functions (what modules call)
    function setBrightness(percent) { ... }
    function suppressOsd() { ... }

    // 4. Component.onCompleted — startup initialization
    Component.onCompleted: { ... }

    // 5. Connections — reactive bindings to QS APIs
    Connections { target: Pipewire ... }

    // 6. Process blocks — external tool interactions
    Process { id: someProc ... }

    // 7. Timers — polling, debounce, auto-clear
    Timer { id: someTimer ... }
}
```

**Integration priority (always try higher first):**

```
1. Quickshell API    — Pipewire, Bluetooth, Hyprland, IdleMonitor
2. FileView          — /proc/*, /sys/* with watchChanges: true (inotify)
3. Process           — CLI tools (nmcli, bluetoothctl, ddcutil, curl)
4. JavaScript logic  — JSON parsing, math, data transformation
5. C++ / native      — last resort
```

**Real examples from this codebase:**

| Service | Integration approach | Why |
|---|---|---|
| `MatusAudioService` | Pipewire API + `PwObjectTracker` | Zero Process spawns, instant reactive updates |
| `MatusDisplayService` | Sequential backend detection: asdbctl → ddcutil → backlight/FileView | Three hardware tiers, auto-detected at startup |
| `MatusBluetoothService` | QS Bluetooth API (listing) + `bluetoothctl` Process (connection state) | Hybrid: API for enumeration, Process for reliability |
| `MatusNetworkService` | `nmcli` Process + `StdioCollector` | No QS API for NetworkManager; consolidated refresh |
| `MatusCpuService` | `FileView` on `/proc/stat` + Timer | File-based data, inotify watch |
| `MatusWeatherService` | `curl` Process + JSON parsing | HTTP API, no local alternative |

**Service startup:** Services are `pragma Singleton` and only instantiated when first referenced. To ensure boot-time startup, add a property binding to an always-loaded component (bar widget or `Osd.qml`).

### 3. Components (`Components/`) — `qs.Components` import

Global reusable UI primitives. These are the visual building blocks used across all modules.

**Conventions:**
- All named with `Matus` prefix
- Accept configuration via properties
- Communicate upward via signals
- **NEVER** import or access Services directly
- All visual values use `Theming.*` tokens
- Registered in `Components/qmldir`

```qml
// Components/MatusSliderRow.qml — accepts props, emits signals
MatusSliderRow {
    title: "Volume"
    value: audioService.outputVolume
    active: !audioService.outputMuted
    onSliderValueChanged: v => audioService.setOutputVolume(v)
    //          ^^^^^^^^ signal — module decides what to do
}
```

**When to extract to global Components:** Visual/interaction pattern appears in 3+ modules.

### 4. Module-Local Code (`Modules/X/`)

Module-specific files that handle domain UI. No `Matus` prefix — plain descriptive names.

#### 4a. Sections — top-level composition blocks

Sections are composed into the module's main layout. They wire services to components and handle section-level interaction logic.

```qml
// Modules/ControlCenter/ConnectivitySection.qml
// Reads from MatusNetworkService and MatusBluetoothService
// Uses MatusControlRow (global component) for display
// Uses MatusDetailHost (global component) for expandable detail views
Column {
    MatusControlRow {
        title: "Network"
        subtitle: MatusServices.MatusNetworkService.wifiConnected ? "..." : "Disconnected"
        active: MatusServices.MatusNetworkService.wifiEnabled
        onToggleClicked: MatusServices.MatusNetworkService.toggleWifi()
    }
    MatusDetailHost {
        source: Qt.resolvedUrl("Widgets/NetworkDetail.qml")
    }
}
```

#### 4b. Module Components (`Modules/X/Components/`)

Shared within a single module. Used when a pattern repeats inside one module but not across others.

```qml
// Modules/ControlCenter/Components/AudioDeviceList.qml
// Reused by both AudioOutputDetail and AudioInputDetail
// Accepts config via properties (title, filterNodes, setDefault)
// Does NOT access services directly — receives callbacks as props
AudioDeviceList {
    title: "Output Devices"
    filterNodes: nodes => nodes.filter(n => n.isSink)
    setDefault: node => MatusAudioService.setDefaultSink(node)
}
```

**When to extract to module Components:** Pattern repeated within the same module (2+ places).

**When to promote to global Components:** Pattern starts being used across multiple modules.

#### 4c. Module Widgets (`Modules/X/Widgets/`)

Detail panels loaded by `MatusDetailHost` via `source: "Widgets/..."`. These are the expandable detail views in the Control Center.

```qml
// Modules/ControlCenter/Widgets/NetworkDetail.qml
// Loaded when user expands the Network section
// Full ownership of network detail UI
// Directly imports and reads from MatusNetworkService
```

**Important Loader caveat:** Always use `source:` (URL to a separate .qml file) rather than `sourceComponent:` (inline Component). In Quickshell, loaded component `id:` is NOT accessible from Repeater delegates inside that loaded component. Pass callbacks through model data properties instead.

---

## Data Flow Patterns

### Pattern 1: Module reads service properties (most common)

```qml
// Module binds to service properties for display
MatusControlRow {
    active: MatusServices.MatusNetworkService.wifiEnabled
    subtitle: MatusServices.MatusNetworkService.wifiConnected ? "Connected" : "Off"
}
```

### Pattern 2: Module calls service functions

```qml
// Module calls service action on user interaction
MatusButton {
    onClicked: MatusServices.MatusNetworkService.toggleWifi()
}
```

### Pattern 3: Module reacts to service signals via Connections

```qml
// Module listens for service events
Connections {
    target: MatusServices.MatusNetworkService
    function onPasswordRequired(ssid) {
        root.showPasswordPopup(ssid);
    }
}
```

### Pattern 4: Module suppresses reactive feedback

```qml
// CC slider suppresses OSD while user is actively dragging
MatusSliderRow {
    onSliderValueChanged: v => {
        MatusAudioService.suppressOsd();
        MatusAudioService.setOutputVolume(v);
    }
}
```

### Pattern 5: Module wires external references via parent

```qml
// Bar.qml wires references to dynamically loaded widgets
function wireWidgetProps(widget, widgetId) {
    switch (widgetId) {
    case "controlCenterToggle":
        if (widget.controlCenter !== undefined)
            widget.controlCenter = controlCenter;
        break;
    }
}
```

### Pattern 6: Section-based panel positioning

```qml
// Panels anchor to whichever bar section their toggle widget occupies
_anchorSection = barWindow.getSectionForWidget("controlCenterToggle");
```

---

## Designing Service Functions

Design as **capability blocks**, not monoliths:

```qml
// Good: composable, each caller chooses what to use
function scanWifi() { ... }
function connectToWifi(ssid, password, bssid) { ... }
function disconnectWifi() { ... }
function forgetWifiNetwork(ssid) { ... }
function toggleWifi() { ... }
```

Each function should:
- Accept all required data as **explicit parameters**
- Update **reactive properties** that modules can bind to
- Make failure explicit via status properties and signals (`connectionStatus`, `connectionResult`)
- Log meaningful state transitions via `MatusLogger`
- Never directly manipulate UI state

**OSD suppression pattern** (used by Audio and Display):

```qml
// Service exposes suppress function + flag
property bool _osdSuppressed: false

function suppressOsd() {
    root._osdSuppressed = true;
    osdSuppressTimer.restart();
}

Timer {
    id: osdSuppressTimer
    interval: 500
    onTriggered: root._osdSuppressed = false
}

// Osd.qml checks the flag before showing reactive OSD
Connections {
    target: MatusAudioService
    function onOutputVolumeChanged() {
        if (MatusAudioService._osdSuppressed) return;
        showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
    }
}
```

**Backend fallback chain pattern** (used by Display):

```qml
// Sequential detection with fallbacks
Component.onCompleted: asdbDetectProc.running = true;

Process { id: asdbDetectProc
    onExited: detected ? setBackend("asdbctl") : ddcDetectProc.running = true
}
Process { id: ddcDetectProc
    onExited: detected ? setBackend("ddcutil") : backlightDetectProc.running = true
}
Process { id: backlightDetectProc
    onExited: detected ? setBackend("backlight") : setBackend("none")
}
```

---

## Component Decision Flowchart

```
New UI element needed?
│
├── Used across multiple modules?
│   └── YES → Does it follow props-in, signals-out?
│       └── YES → Global Component (Components/Matus*.qml)
│       └── NO  → Refactor to follow the pattern first
│
├── Used in 2+ places within one module?
│   └── YES → Module Component (Modules/X/Components/*.qml)
│
├── Is it a detail panel loaded by MatusDetailHost?
│   └── YES → Module Widget (Modules/X/Widgets/*.qml)
│
├── Is it a top-level section composed into a module layout?
│   └── YES → Module Section (Modules/X/*.qml, registered in module qmldir)
│
└── Used in only one place?
    └── Keep it inline in the module file
```

---

## Migration Checklist

When extracting shared logic:

1. **Write the flow in module code first** — clear behavior, working implementation
2. **Mark repeated chunks** across modules that do the same system interaction
3. **Extract only repeated, non-domain chunks** to a Service (or Component for visual patterns)
4. **Replace one caller → verify → replace remaining callers**
5. **Keep domain policy in modules** (panel visibility, animation timing, user interaction)
6. **Run verification:** `./scripts/check.sh` lint, visual test, confirm all flows still work

When promoting a module component to global:

1. **Rename with `Matus` prefix**
2. **Replace service imports with props/signals** — component must not import services
3. **Move to `Components/` and register in `Components/qmldir`**
4. **Update all import statements** across modules
5. **Run `./scripts/check.sh`**

---

## Anti-Patterns

| Anti-Pattern | Problem | Example |
|---|---|---|
| **God service** | One huge service handles unrelated concerns | `MatusSystemService` doing audio + network + bluetooth |
| **Leaky component** | Component directly imports and calls a service | `MatusSlider` calling `MatusAudioService.setVolume()` internally |
| **Module doing system I/O** | Module spawns Process for data a service should own | `NetworkDetail.qml` running `nmcli` directly instead of using `MatusNetworkService` |
| **Over-abstraction** | Extracting to global Component when used by only one module | A highly specific settings panel extracted as a global component |
| **Premature service** | Creating a service for a one-off operation | A single Process call used in one place |
| **Inconsistent API** | Service functions with different argument styles | `setVolume(percent)` vs `volume(value, type)` in the same service |
| **Inline visual values** | Hardcoded font sizes, spacing, or colors in modules | `font.pixelSize: 14` instead of `Theming.fontSizeNormal` |
| **Missing OSD suppression** | Module changes service value without calling `suppressOsd()` | CC slider triggers redundant OSD popup |

---

## Example: Adding a New Service

**Scenario:** Add a VPN service for WireGuard management.

**Step 1 — Write the flow in a module first:**

```qml
// Modules/ControlCenter/Widgets/VpnDetail.qml (draft)
Process {
    id: wgShowProc
    command: ["wg", "show"]
    // ... parse output inline
}
```

**Step 2 — Extract to service when a second caller appears** (e.g., bar widget wants VPN status):

```qml
// Services/MatusVpnService.qml
pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

Item {
    id: root

    property bool connected: false
    property string activeInterface: ""
    property var tunnels: []

    function connect(name) { ... }
    function disconnect(name) { ... }
    function toggle(name) { ... }

    // Process blocks for wg/nmcli interaction
    // Reactive properties for module bindings
}
```

**Step 3 — Register in `Services/qmldir`:**

```
singleton MatusVpnService 1.0 MatusVpnService.qml
```

**Step 4 — Modules consume the service:**

```qml
// Bar widget reads properties
MatusBarWidget {
    Text { text: MatusVpnService.connected ? "vpn_lock" : "vpn_lock_off" }
}

// CC detail panel calls functions + reads properties
MatusControlRow {
    active: MatusVpnService.connected
    onToggleClicked: MatusVpnService.toggle("wg0")
}
```

---

## Example: Adding a New Module Section

**Scenario:** Add a VPN section to the Control Center.

**Step 1 — Create the section file:**

```qml
// Modules/ControlCenter/VpnSection.qml
import "../../Services" as MatusServices
import QtQuick
import qs.Components
import qs.Core

Column {
    id: root
    width: parent.width
    spacing: Theming.spacingSm

    MatusControlRow {
        width: parent.width
        title: "VPN"
        subtitle: MatusVpnService.connected ? "Connected" : "Off"
        iconName: "vpn_lock"
        active: MatusVpnService.connected
        expandable: true
        expanded: root.expandedSection === "vpn"
        onToggleClicked: MatusVpnService.toggle("wg0")
        onExpandClicked: root.expandRequested("vpn")
    }

    MatusDetailHost {
        section: "vpn"
        expandedSection: root.expandedSection
        detailHeight: root.detailHeightForSection ? root.detailHeightForSection("vpn") : 300
        source: Qt.resolvedUrl("Widgets/VpnDetail.qml")
    }
}
```

**Step 2 — Create the detail widget:**

```qml
// Modules/ControlCenter/Widgets/VpnDetail.qml
import "../../../Services" as MatusServices
import QtQuick
import qs.Core

Rectangle {
    // VPN tunnel list, connect/disconnect UI
    // Reads from MatusVpnService
}
```

**Step 3 — Register in `Modules/ControlCenter/qmldir` and compose into `ControlCenter.qml`.**

---

## Mental Model

```
New feature?
│
├── Needs system interaction?
│   ├── Used by 2+ modules?  → Create/extend Service
│   └── Used by 1 module?    → Keep Process logic in module
│
├── Needs a new UI element?
│   ├── Used across modules?  → Global Component (Components/)
│   ├── Used within 1 module? → Module Component (Modules/X/Components/)
│   ├── Detail panel?         → Module Widget (Modules/X/Widgets/)
│   └── One-off layout?       → Keep inline
│
└── Needs user configuration?
    └── Add to MatusConfig + Settings panel
```

Your architecture in one sentence: **Modules orchestrate domain rules and user interaction, Services centralize reusable system mechanics with reactive properties, and Components provide shared visual primitives — with module-local code handling domain-specific UI that doesn't generalize.**

---
name: code-structure
description: Architectural layers mapping and domain boundaries lookup. Use when adding new services, refactoring shared logic, or deciding where code belongs (Core vs Services vs Components vs Modules vs Backend).
---

# Code Structure Architecture

Matushell enforces a strict 5-layer separation of concerns.

---

## 1. Architectural Layers

| Layer | Location | Purpose & Constraints |
|---|---|---|
| **Core** | `Core/` | Global singletons (`Theming`, `MatusConfig`, `MatusMotion`, `MatusOverlays`, `MatusLogger`, `MatusTime`, `MatusDebounce`). Used across all layers. |
| **Services** | `Services/` | Operational systems interaction (Pipewire, Network, Bluetooth, Taskbar, UPower). Single source of truth for frontend state. Exposes properties and signals. *No UI layout logic.* Boot-critical services anchored in `MatusStartService.qml`. |
| **Go Backend** | `backend/` | Daemon (`cmd/matus/`) and isolated subsystems (`internal/*`). Offloads polling, metrics, DDC/CI, Matugen worker pools, CAVA streaming, and Wayland screencopy/loupe via `$XDG_RUNTIME_DIR/matus.sock`. |
| **Components** | `Components/` | Shared reusable UI building blocks (`qs.Components.Buttons`, `Sliders`, `Rows`, `Overlays`, `Shapes`, `Visual`). Accepts props and emits signals. **RULE:** Never import services or access system state directly. |
| **Modules** | `Modules/` | Feature modules orchestrating panel layouts, user interactions, and lifecycles (`UnifiedShell`, `Bar`, `Drawers`, `Hub`, `AreaPicker`, `Lockscreen`, `Polkit`, `Background`). Binds services to components. |

---

## 2. Service Integration Priority Ladder

Always climb the integration ladder from highest to lowest:

```
1. Quickshell API    → Direct reactive properties (Pipewire, UPower, BlueZ, Wayland)
2. Go Daemon Socket  → Metrics, CAVA, DDC/CI, Matugen pools, Screencopy ($XDG_RUNTIME_DIR/matus.sock)
3. FileView          → Passive inotify watching of persistent disk state (colors.json, /proc/uptime)
4. Process (One-shot)→ Isolated external CLI tasks (bluetoothctl pair, yad)
5. QML JS Logic      → UI data mapping, layout math, and time string formatting
```

> **RULE:** Never spawn a `Process` or run a polling `Timer` in QML for tasks handled by native Quickshell APIs or the Go daemon.

---

## 3. Component Extraction Decision Flowchart

```
New UI element needed?
├── Used across multiple feature modules?
│   └── YES → Global Component (`Components/<Subfolder>/Matus*.qml`, no service imports)
├── Used in 2+ places within a single module?
│   └── YES → Module Component (`Modules/<Feature>/Components/*.qml`)
├── Detail viewport loaded in MatusDetailHost?
│   └── YES → Module Detail Panel (`Modules/<Feature>/Details/*.qml`)
└── Used in only one place?
    └── Keep it inline in the module file
```

---

## 4. Boot Service Anchoring (`Services/MatusStartService.qml`)

Services are `pragma Singleton` and only construct on first reference. Services that must run in the background (even with panels closed or destroy-on-close) MUST be anchored in `Services/MatusStartService.qml`:
- Core Daemon Gateway: `MatusDaemonService`
- Connectivity & Power: `MatusNetworkService`, `MatusBluetoothService`, `MatusBatteryService`, `MatusPowerProfileService`, `MatusIdleService`, `MatusDisplayService`, `MatusNightLightService`, `MatusGpuService`
- Media & System: `MatusMprisService`, `MatusFaceService`, `MatusSystemService`, `MatusWallpaperService`, `MatusMatugenService`
- Productivity Timers: `MatusAlarmService`, `MatusTimerService`, `MatusStopwatchService`, `MatusPomodoroService`

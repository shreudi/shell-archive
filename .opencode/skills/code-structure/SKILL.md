---
name: code-structure
description: Architectural layers mapping and domain boundaries lookup. Use when adding new services, refactoring shared logic, or deciding where code belongs (Services vs. Components vs. Modules).
---

# Code Structure Architecture

Matushell enforces a strict 3-layer separation of concerns.

## 1. Architectural Layers

| Layer | Location | Purpose & Constraints |
|---|---|---|
| **Core** | `Core/` | Global singletons (`Theming`, `MatusConfig`, `MatusLogger`). Used by all layers. |
| **Services** | `Services/` | Operational systems interaction (Pipewire, Bluetooth, etc.). **Single source of truth** for state. Exposes properties and signals. *No UI logic.* |
| **Components** | `Components/` | Reusable global visual primitives (`MatusButton`, `MatusSlider`). Accepts props and emits signals. **RULE:** Never import services or access system state directly. |
| **Modules** | `Modules/` | Orchestrates panel layouts, user interactions, and lifecycles. Binds service properties to component properties. |
| **Module-Local** | `Modules/X/` | Domain-specific UI: top-level sections (`ConnectivitySection`), internal components (`AudioDeviceList`), or widgets loaded in `MatusDetailHost` (`NetworkDetail`). |

---

## 2. Core Service Rules
*   **API Priority:** Native Quickshell APIs (`Quickshell.Services.*`) and inotify `FileView` watchers always take priority over spawning `Process` commands.
*   **DDC / Apple Display:** Query once at startup only. Never poll. Write asynchronously using `Quickshell.execDetached()`.
*   *Reference:* For detailed services implementation and fallback patterns, see **`docs/architecture/system-services.md`**.

---

## 3. Component Hierarchy Flowchart

```
New UI element needed?
├── Used across multiple modules?
│   └── YES → Global Component (`Components/Matus*.qml`, no service imports)
├── Used in 2+ places within one module?
│   └── YES → Module Component (`Modules/X/Components/*.qml`)
├── Detail panel loaded in MatusDetailHost?
│   └── YES → Module Widget (`Modules/X/Widgets/*.qml`)
└── Used in only one place?
    └── Keep it inline in the module file
```
*   *Reference:* For component API signatures and loader viewport gotchas, see **`docs/ui/components.md`**.

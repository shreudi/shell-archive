# Imports, VFS Scanner & qmlls Resolution

<!--
Agent Navigation Card:
- Domain: Quickshell VFS Scanner, Module Import Conventions, Anchor Imports, and qmlls
- Primary Rule: Absolute dotted `qs.*` imports only (no `qmldir` files)
- Key Tools: `make qml-fmt`, `make qml-lint`, `qml-lint-conventions.py`
- Related Docs: .agents/docs/constraints/gotchas.md, .agents/docs/constraints/performance.md
- Relevant Skills: code-structure, code-convention
-->

## 1. How Quickshell's Scanner Works

Quickshell uses a **virtual file system (VFS)** to make `qs.*` imports work without manual `qmldir` files or C++ plugins. The scanner (`src/core/scan.cpp`) builds this VFS at startup.

### 1.1 Import-Driven Scanner Architecture

The scanner does **not** recursively walk the directory tree. It is strictly import-driven:

1. Starts at `quickshell/shell.qml` (the entry point — the entry file's directory is the `qs.*` import root).
2. Parses every `import qs.X.Y` statement.
3. Resolves the module name to a directory path (`qs.Components.Buttons` → `quickshell/Components/Buttons/`).
4. Calls `scanDir()` on that directory — reads all `.qml` files, synthesizes a `qmldir`, and follows their imports recursively.

**Directories that no scanned file imports are invisible.** They get no synthesized `qmldir` in the VFS, causing `"module not installed"` errors at runtime and unresolved types in qmlls.

### 1.2 Two VFS Layers

Both are populated from the same scanner pass:

| Layer | Purpose | Mechanism |
|-------|---------|-----------|
| **Runtime VFS** | Intercepts `qs://` file loads at QML-engine level | `QsInterceptNetworkAccessManager` (`qsintercept.cpp`) — checks `fileIntercepts` map |
| **qmlls VFS** | Lets VSCode's qmlls resolve `qs.*` imports | `toolsupport.cpp` writes synthesized qmldirs + symlinks real files into `vfs/<hash>/qs/` |

### 1.3 qmldir Synthesis Rules

For each scanned directory:
- **No real `qmldir` exists:** Scanner synthesizes one listing all uppercase-starting `*.qml` files and inserts it into `fileIntercepts` (visible to runtime and qmlls).
- **Real `qmldir` exists:** Scanner reads the on-disk file but does **not** mirror it to `fileIntercepts`. **Never create `qmldir` files** — a manual qmldir breaks auto-synthesized VFS resolution.

---

## 2. Scanner Anchor Imports

### 2.1 The Problem
Directories loaded dynamically — via `Loader { source: "Widgets/Clock.qml" }` string URLs or `Repeater` models — are **not** seen by the static scanner. The scanner only parses `import` statements.

### 2.2 The Solution
Add an explicit scanner anchor import in a parent file that is already part of the scan chain.
**The `as` alias is mandatory** to avoid type name collisions.

```qml
// Example in quickshell/Modules/Bar/BarContent.qml:
import qs.Modules.Bar.Components
import qs.Modules.Bar.Widgets as BarWidgets
```

### 2.3 Active Scanner Anchor Imports

| File | Anchor Imports | Purpose |
|:---|:---|:---|
| `quickshell/Modules/Bar/BarContent.qml` | `qs.Modules.Bar.Components`, `qs.Modules.Bar.Widgets as BarWidgets` | Dynamic bar widget resolution via `getWidgetUrl()` |
| `quickshell/Modules/Bar/BarContent.qml` | `qs.Modules.Bar.Hitboxes as BarHitboxes` | Hover/section/island hitboxes (static; alias anchors the directory) |
| `quickshell/Modules/UnifiedShell/ShellBackgrounds.qml` | `qs.Modules.Bar.Background as BarBackgrounds` | Bar background silhouettes (static; alias anchors the directory) |
| `quickshell/Modules/Bar/Sidebar/Dialogs/SidebarDialogHost.qml` | `qs.Modules.Bar.Sidebar.Dialogs.Details as Details` | CC detail dialogs (Network/Bluetooth/Audio) loaded dynamically through the warm dialog host |
| `quickshell/Modules/UnifiedShell/ShellOverlays.qml` | `qs.Modules.Bar.Popout.SystemTray as SystemTray` | System tray popout dynamically instantiated via loader |

---

## 3. Import Conventions & Linter Rules

### 3.1 Dotted Module Paths
All QML imports must use absolute `qs.*` paths:
```qml
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Modules.Bar.Sidebar.ControlCenter
```
*Note:* Relative imports (`import "../Components"`) are permitted **only** for `.js` files.

### 3.2 Canonical Import Ordering
Enforced by `scripts/dev/qml-lint-conventions.py` (and `make qml-fmt`):

1. `QtQuick` / `QtQuick.*`
2. Other `Qt*` (e.g. `Qt5Compat.GraphicalEffects`)
3. `Quickshell` / `Quickshell.*`
4. `M3Shapes` (if used)
5. `qs.Core`
6. `qs.Services`
7. `qs.Components.*` (ordered by folder depth, shallowest first)
8. `qs.Modules.*` (ordered by folder depth, shallowest first)
9. Relative imports (`.js` files only)

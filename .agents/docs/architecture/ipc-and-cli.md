# Quickshell IPC & CLI Routing (`quickshell/Modules/Ipc`)

<!--
Agent Navigation Card:
- Domain: Frontend IPC Handlers & CLI Method Dispatch
- Primary Code Locations: `quickshell/Modules/Ipc/`, `backend/cmd/matus/`
- CLI Entrypoint: `matus shell <target> <method> [args...]`
- Native Quickshell Command: `qs -p ~/.config/quickshell/matushell/quickshell/shell.qml ipc call <target> <method>`
- Key Symbols: `IpcHandler`, `ShellIpc`, `ThemeIpc`, `WallpaperIpc`, `CavaIpc`, `DndIpc`, `GamemodeIpc`, `KeepAwakeIpc`, `LockIpc`, `NightlightIpc`, `OverviewIpc`
- Related Docs: .agents/docs/backend/cli-reference.md, .agents/docs/backend/ipc-protocol.md, .agents/docs/architecture/unified-shell.md
- Relevant Skills: code-structure, backend-dev
-->

## 1. Overview

Matushell exposes an IPC interface using Quickshell's native `IpcHandler` component. This allows external shell scripts, user keybindings, and the `matus` CLI binary to invoke JavaScript methods inside the running QML engine directly.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                             CLI & Script Callers                            │
│           matus shell wallpaper set ... / matus shell theme set-mode dark / matus shell dnd toggle     │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │ (qs -p ~/.config/quickshell/matushell/quickshell/shell.qml ipc call ...)
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                          Quickshell QML IPC Root                            │
│                             (quickshell/Modules/Ipc/)                                  │
│                                                                             │
│  ┌──────────────────────┐  ┌──────────────────────┐  ┌────────────────────┐ │
│  │ WallpaperIpc         │  │ ThemeIpc             │  │ CavaIpc            │ │
│  │ • set(path)          │  │ • mode(dark/light)   │  │ • enable/disable   │ │
│  │ • preview(path)      │  │ • scheme(name)       │  │ • toggle/status    │ │
│  │ • stopPreview()      │  │ • recolor()          │  └────────────────────┘ │
│  └──────────────────────┘  └──────────────────────┘                         │
│  ┌──────────────────────┐  ┌──────────────────────┐  ┌────────────────────┐ │
│  │ DndIpc               │  │ GamemodeIpc          │  │ KeepAwakeIpc       │ │
│  │ • toggle/status      │  │ • toggle/status      │  │ • toggle/status    │ │
│  └──────────────────────┘  └──────────────────────┘  └────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Directory & Handler Map

All IPC handlers live in `quickshell/Modules/Ipc/`. `ShellIpc.qml` acts as the root container QML item that aggregates and instantiates all individual handlers on startup:

| File | Target Name | Supported Methods | Description |
| :--- | :--- | :--- | :--- |
| `WallpaperIpc.qml` | `wallpaper` | `apply(path)`, `set(path)`, `random()`, `current()`, `preview(path)`, `stopPreview()`, `toggle()`, `enable()`, `disable()`, `setEnabled(bool)`, `status()` | Controls wallpaper display, file paths, and live theme previews |
| `ThemeIpc.qml` | `theme` | `getMode()`, `setMode(mode)`, `toggle()`, `getSchemeType()`, `setSchemeType(type)`, `getSchemeTypes()`, `recolor()`, `status()` | Controls Dark/Light mode and Material You schemes |
| `CavaIpc.qml` | `cava` | `enable()`, `disable()`, `toggle()`, `status()` | Controls background audio visualizer rendering |
| `DndIpc.qml` | `dnd` | `enable()`, `disable()`, `toggle()`, `status()` | Controls Do Not Disturb notification suppression |
| `GamemodeIpc.qml` | `gamemode` | `enable()`, `disable()`, `toggle()`, `status()` | Toggles Game Mode (disables animations & blur) |
| `KeepAwakeIpc.qml` | `keepawake`| `enable()`, `disable()`, `toggle()`, `status()` | Controls Wayland idle inhibition |
| `LockIpc.qml` | `lock` | `lock()`, `status()` | Engages the session lock screen or reports lock state |
| `NightlightIpc.qml` | `nightlight` | `enable()`, `disable()`, `toggle()`, `setEnabled(bool)`, `status()` | Controls the hyprsunset blue-light filter via the daemon (`MatusNightLightService`) |
| `OverviewIpc.qml` | `overview` | `toggle()`, `open()`, `close()` | Toggles, opens, or closes the workspace overview |
| `RecordIpc.qml` | `record` | `fullscreen()`, `region()`, `stop()`, `pause()`, `status()` | Controls screen recording and region picker |
| `ScreenshotIpc.qml` | `screenshot` | `fullscreen()`, `region()` | Triggers fullscreen or region screenshot capture |
| `ShellIpc.qml` | *(container)*| *(hosts child handlers)* | Root container aggregating all `IpcHandler` components in `quickshell/shell.qml` |

---

## 3. Handler Implementation Pattern

Every handler wraps `Quickshell.IpcHandler` and exposes public methods callable via IPC:

```qml
// Example: quickshell/Modules/Ipc/WallpaperIpc.qml
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

IpcHandler {
    target: "wallpaper"

    function set(path: string): string {
        var err = MatusGamemodeService.checkIpcLock("wallpaper", "Wallpaper");
        if (err !== "") return err;
        MatusWallpaperService.applyWallpaper(path);
        MatusLogger.log("Ipc", "Applied wallpaper via IPC: " + path);
        return MatusWallpaperService.resolvedPath();
    }

    function status(): string {
        return MatusWallpaperService.enabled ? "enabled" : "disabled";
    }
}
```

---

## 4. Invocation Routing

When a user runs a CLI command such as `matus shell wallpaper set ~/Pictures/bg.png`, the execution routes as follows:

1. `matus` CLI intercepts the command in `backend/cmd/matus/main.go`.
2. `matus shell` is a generic passthrough: the kebab-case method name is converted to camelCase (`set-mode` → `setMode`, `stop-preview` → `stopPreview`) and forwarded; remaining args pass verbatim.
3. Executes `qs -p ~/.config/quickshell/matushell/quickshell/shell.qml ipc call wallpaper set ~/Pictures/bg.png` — args are passed verbatim: an unquoted `~` was already expanded by the user's shell before `matus` saw it, but a quoted `"~/…"` is *not* `~`-expanded by the CLI and reaches the handler literally.
4. Quickshell routes the call to the registered `IpcHandler { target: "wallpaper" }`.
5. The method runs on the Qt Quick event loop and returns the string response to the caller.

There are no per-target CLI wrappers: `matus shell <target> <method>` covers every handler above, and new targets/methods need zero CLI changes. The only top-level capture commands are `matus screenshot` and `matus record`, which fall back to native Go capture when the shell is inactive (see `.agents/docs/backend/cli-reference.md`).

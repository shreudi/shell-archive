# Quickshell IPC & CLI Routing (`Modules/Ipc`)

<!--
Agent Navigation Card:
- Domain: Frontend IPC Handlers & CLI Method Dispatch
- Primary Code Locations: `Modules/Ipc/`, `backend/cmd/matus/`
- CLI Entrypoint: `matus shell <target> <method> [args...]`
- Native Quickshell Command: `quickshell -c matushell ipc call <target> <method>`
- Key Symbols: `IpcHandler`, `ShellIpc`, `ThemeIpc`, `WallpaperIpc`, `CavaIpc`, `DndIpc`, `GamemodeIpc`, `KeepAwakeIpc`
- Related Docs: docs/backend/cli-reference.md, docs/backend/ipc-protocol.md, docs/architecture/unified-shell.md
-->

## 1. Overview

Matushell exposes an IPC interface using Quickshell's native `IpcHandler` component. This allows external shell scripts, user keybindings, and the `matus` CLI binary to invoke JavaScript methods inside the running QML engine directly.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                             CLI & Script Callers                            │
│           matus wallpaper set ... / matus theme dark / matus dnd toggle     │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │ (quickshell -c matushell ipc call ...)
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                          Quickshell QML IPC Root                            │
│                             (Modules/Ipc/)                                  │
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

All IPC handlers live in `Modules/Ipc/` and are registered inside `ShellRoot` on startup:

| File | Target Name | Supported Methods | Description |
| :--- | :--- | :--- | :--- |
| `WallpaperIpc.qml` | `wallpaper` | `set`, `current`, `preview`, `stopPreview`, `toggle`, `enable`, `disable`, `status` | Controls wallpaper display, file paths, and live color previews |
| `ThemeIpc.qml` | `theme` | `mode`, `scheme`, `schemes`, `toggle`, `recolor`, `status` | Controls Dark/Light mode and Material You schemes |
| `CavaIpc.qml` | `cava` | `enable`, `disable`, `toggle`, `status` | Controls background audio visualizer rendering |
| `DndIpc.qml` | `dnd` | `enable`, `disable`, `toggle`, `status` | Controls Do Not Disturb notification suppression |
| `GamemodeIpc.qml` | `gamemode` | `enable`, `disable`, `toggle`, `status` | Toggles Game Mode (disables animations & blur) |
| `KeepAwakeIpc.qml` | `keepawake`| `enable`, `disable`, `toggle`, `status` | Controls Wayland idle inhibition |
| `ShellIpc.qml` | `shell` | `version`, `ping` | Global health check and version queries |

---

## 3. Handler Implementation Pattern

Every handler wraps `Quickshell.IpcHandler` and exposes public methods callable via IPC:

```qml
// Example: Modules/Ipc/WallpaperIpc.qml
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Services

IpcHandler {
    target: "wallpaper"

    function set(path: string): string {
        if (!path) return "error: missing path";
        MatusConfig.wallpaperPath = path;
        MatusDaemonService.send("recolor", {
            image_path: path,
            mode: Theming.isDark ? "dark" : "light",
            scheme: Theming.activeScheme
        });
        return "ok";
    }

    function status(): string {
        return MatusConfig.wallpaperEnabled ? "enabled" : "disabled";
    }
}
```

---

## 4. Invocation Routing

When a user runs a CLI command such as `matus wallpaper set ~/Pictures/bg.png`, the execution routes as follows:

1. `matus` CLI intercepts the command in `backend/cmd/matus/main.go`.
2. Resolves relative file paths (e.g. `~/...` to `/home/user/...`).
3. Executes `quickshell -c matushell ipc call wallpaper set /home/user/Pictures/bg.png`.
4. Quickshell routes the call to the registered `IpcHandler { target: "wallpaper" }`.
5. The method runs on the Qt Quick event loop and returns the string response to the caller.

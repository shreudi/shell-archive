pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Wallpaper (target: "wallpaper").
// Controls wallpaper background visibility and rendering.
IpcHandler {
    id: root

    function disable(): string {
        var err = MatusGamemodeService.checkIpcLock("wallpaper", "Wallpaper");
        if (err !== "")
            return err;
        MatusWallpaperService.enabled = false;
        MatusLogger.log("Ipc", "Wallpaper disabled via IPC");
        return "disabled";
    }

    function enable(): string {
        var err = MatusGamemodeService.checkIpcLock("wallpaper", "Wallpaper");
        if (err !== "")
            return err;
        MatusWallpaperService.enabled = true;
        MatusLogger.log("Ipc", "Wallpaper enabled via IPC");
        return "enabled";
    }

    function toggle(): string {
        var err = MatusGamemodeService.checkIpcLock("wallpaper", "Wallpaper");
        if (err !== "")
            return err;
        MatusWallpaperService.enabled = !MatusWallpaperService.enabled;
        MatusLogger.log("Ipc", "Wallpaper toggled to " + MatusWallpaperService.enabled + " via IPC");
        return status();
    }

    function setEnabled(enabled: bool): string {
        var err = MatusGamemodeService.checkIpcLock("wallpaper", "Wallpaper");
        if (err !== "")
            return err;
        MatusWallpaperService.enabled = enabled;
        MatusLogger.log("Ipc", "Wallpaper set to " + enabled + " via IPC");
        return status();
    }

    function isEnabled(): bool {
        return MatusWallpaperService.enabled;
    }

    function status(): string {
        return MatusWallpaperService.enabled ? "enabled" : "disabled";
    }

    target: "wallpaper"
}

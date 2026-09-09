pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Wallpaper (target: "wallpaper").
// Controls wallpaper background visibility and rendering.
IpcHandler {
    id: root

    function disable(): void {
        MatusWallpaperService.enabled = false;
        MatusLogger.log("Ipc", "Wallpaper disabled via IPC");
    }

    function enable(): void {
        MatusWallpaperService.enabled = true;
        MatusLogger.log("Ipc", "Wallpaper enabled via IPC");
    }

    function toggle(): void {
        MatusWallpaperService.enabled = !MatusWallpaperService.enabled;
        MatusLogger.log("Ipc", "Wallpaper toggled to " + MatusWallpaperService.enabled + " via IPC");
    }

    function setEnabled(enabled: bool): void {
        MatusWallpaperService.enabled = enabled;
        MatusLogger.log("Ipc", "Wallpaper set to " + enabled + " via IPC");
    }

    function isEnabled(): bool {
        return MatusWallpaperService.enabled;
    }

    function status(): string {
        return MatusWallpaperService.enabled ? "enabled" : "disabled";
    }

    target: "wallpaper"
}

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Game Mode (target: "gamemode").
// Coordinates shell states (DND, keep awake, disable shell on fullscreen, CAVA, wallpaper)
// and applies Hyprland performance overrides via hypreval.
IpcHandler {
    id: root

    function disable(): void {
        MatusGamemodeService.disable();
        MatusLogger.log("Ipc", "Game mode disabled via IPC");
    }

    function enable(): void {
        MatusGamemodeService.enable();
        MatusLogger.log("Ipc", "Game mode enabled via IPC");
    }

    function toggle(): void {
        MatusGamemodeService.toggle();
        MatusLogger.log("Ipc", "Game mode toggled to " + MatusGamemodeService.active + " via IPC");
    }

    function setEnabled(enabled: bool): void {
        MatusGamemodeService.setEnabled(enabled);
        MatusLogger.log("Ipc", "Game mode set to " + enabled + " via IPC");
    }

    function isEnabled(): bool {
        return MatusGamemodeService.active;
    }

    function status(): string {
        return MatusGamemodeService.active ? "enabled" : "disabled";
    }

    target: "gamemode"
}

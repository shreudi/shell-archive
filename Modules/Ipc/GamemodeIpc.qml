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

    function disable(): string {
        MatusGamemodeService.disable();
        MatusLogger.log("Ipc", "Game mode disabled via IPC");
        return "disabled";
    }

    function enable(): string {
        MatusGamemodeService.enable();
        MatusLogger.log("Ipc", "Game mode enabled via IPC");
        return "enabled";
    }

    function toggle(): string {
        MatusGamemodeService.toggle();
        MatusLogger.log("Ipc", "Game mode toggled to " + MatusGamemodeService.active + " via IPC");
        return status();
    }

    function setEnabled(enabled: bool): string {
        MatusGamemodeService.setEnabled(enabled);
        MatusLogger.log("Ipc", "Game mode set to " + enabled + " via IPC");
        return status();
    }

    function isEnabled(): bool {
        return MatusGamemodeService.active;
    }

    function status(): string {
        return MatusGamemodeService.active ? "enabled" : "disabled";
    }

    target: "gamemode"
}

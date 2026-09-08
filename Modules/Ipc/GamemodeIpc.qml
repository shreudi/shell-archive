pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

// IPC handler for Game Mode / fullscreen shell disable (target: "gamemode").
// When enabled, the shell, popouts, and shortcuts are disabled on fullscreen windows to permit direct scanout.
IpcHandler {
    id: root

    function disable(): void {
        MatusConfig.disableShellOnFullscreen = false;
        MatusLogger.log("Ipc", "Game mode (disable shell on fullscreen) disabled via IPC");
    }

    function enable(): void {
        MatusConfig.disableShellOnFullscreen = true;
        MatusLogger.log("Ipc", "Game mode (disable shell on fullscreen) enabled via IPC");
    }

    function toggle(): void {
        MatusConfig.disableShellOnFullscreen = !MatusConfig.disableShellOnFullscreen;
        MatusLogger.log("Ipc", "Game mode toggled to " + MatusConfig.disableShellOnFullscreen + " via IPC");
    }

    function setEnabled(enabled: bool): void {
        MatusConfig.disableShellOnFullscreen = enabled;
        MatusLogger.log("Ipc", "Game mode set to " + enabled + " via IPC");
    }

    function isEnabled(): bool {
        return MatusConfig.disableShellOnFullscreen;
    }

    function status(): string {
        return MatusConfig.disableShellOnFullscreen ? "enabled" : "disabled";
    }

    target: "gamemode"
}

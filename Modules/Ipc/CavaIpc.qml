pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Cava service and all visualizer consumers (target: "cava").
// Completely disables the Cava audio process and unloads both background and bar visualizers.
IpcHandler {
    id: root

    function disable(): void {
        MatusCavaService.enabled = false;
        MatusLogger.log("Ipc", "Cava and all visualizers disabled via IPC");
    }

    function enable(): void {
        MatusCavaService.enabled = true;
        MatusLogger.log("Ipc", "Cava and all visualizers enabled via IPC");
    }

    function toggle(): void {
        MatusCavaService.enabled = !MatusCavaService.enabled;
        MatusLogger.log("Ipc", "Cava toggled to " + MatusCavaService.enabled + " via IPC");
    }

    function setEnabled(enabled: bool): void {
        MatusCavaService.enabled = enabled;
        MatusLogger.log("Ipc", "Cava set to " + enabled + " via IPC");
    }

    function isEnabled(): bool {
        return MatusCavaService.enabled;
    }

    target: "cava"
}

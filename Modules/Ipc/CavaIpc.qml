pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Cava service and all visualiser consumers (target: "cava").
// Completely disables the Cava audio process and unloads both background and bar visualisers.
IpcHandler {
    id: root

    function disable(): string {
        var err = MatusGamemodeService.checkIpcLock("cava", "Cava");
        if (err !== "")
            return err;
        MatusCavaService.enabled = false;
        MatusLogger.log("Ipc", "Cava and all visualisers disabled via IPC");
        return "disabled";
    }

    function enable(): string {
        var err = MatusGamemodeService.checkIpcLock("cava", "Cava");
        if (err !== "")
            return err;
        MatusCavaService.enabled = true;
        MatusLogger.log("Ipc", "Cava and all visualisers enabled via IPC");
        return "enabled";
    }

    function toggle(): string {
        var err = MatusGamemodeService.checkIpcLock("cava", "Cava");
        if (err !== "")
            return err;
        MatusCavaService.enabled = !MatusCavaService.enabled;
        MatusLogger.log("Ipc", "Cava toggled to " + MatusCavaService.enabled + " via IPC");
        return status();
    }

    function setEnabled(enabled: bool): string {
        var err = MatusGamemodeService.checkIpcLock("cava", "Cava");
        if (err !== "")
            return err;
        MatusCavaService.enabled = enabled;
        MatusLogger.log("Ipc", "Cava set to " + enabled + " via IPC");
        return status();
    }

    function isEnabled(): bool {
        return MatusCavaService.enabled;
    }

    function status(): string {
        return MatusCavaService.enabled ? "enabled" : "disabled";
    }

    target: "cava"
}

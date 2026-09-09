pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Keep Awake / idle inhibition (target: "keepawake").
// Prevents screen locking, display sleep, and system suspend while active.
IpcHandler {
    id: root

    function disable(): string {
        var err = MatusGamemodeService.checkIpcLock("keepawake", "Keep awake");
        if (err !== "")
            return err;
        MatusConfig.idleInhibited = false;
        MatusLogger.log("Ipc", "Keep awake disabled via IPC");
        return "disabled";
    }

    function enable(): string {
        var err = MatusGamemodeService.checkIpcLock("keepawake", "Keep awake");
        if (err !== "")
            return err;
        MatusConfig.idleInhibited = true;
        MatusLogger.log("Ipc", "Keep awake enabled via IPC");
        return "enabled";
    }

    function toggle(): string {
        var err = MatusGamemodeService.checkIpcLock("keepawake", "Keep awake");
        if (err !== "")
            return err;
        MatusIdleService.toggle();
        MatusLogger.log("Ipc", "Keep awake toggled to " + MatusConfig.idleInhibited + " via IPC");
        return status();
    }

    function setEnabled(enabled: bool): string {
        var err = MatusGamemodeService.checkIpcLock("keepawake", "Keep awake");
        if (err !== "")
            return err;
        MatusConfig.idleInhibited = enabled;
        MatusLogger.log("Ipc", "Keep awake set to " + enabled + " via IPC");
        return status();
    }

    function isEnabled(): bool {
        return MatusConfig.idleInhibited;
    }

    function status(): string {
        return MatusConfig.idleInhibited ? "enabled" : "disabled";
    }

    target: "keepawake"
}

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Keep Awake / idle inhibition (target: "keepawake").
// Prevents screen locking, display sleep, and system suspend while active.
IpcHandler {
    id: root

    function disable(): void {
        MatusConfig.idleInhibited = false;
        MatusLogger.log("Ipc", "Keep awake disabled via IPC");
    }

    function enable(): void {
        MatusConfig.idleInhibited = true;
        MatusLogger.log("Ipc", "Keep awake enabled via IPC");
    }

    function toggle(): void {
        MatusIdleService.toggle();
        MatusLogger.log("Ipc", "Keep awake toggled to " + MatusConfig.idleInhibited + " via IPC");
    }

    function setEnabled(enabled: bool): void {
        MatusConfig.idleInhibited = enabled;
        MatusLogger.log("Ipc", "Keep awake set to " + enabled + " via IPC");
    }

    function isEnabled(): bool {
        return MatusConfig.idleInhibited;
    }

    function status(): string {
        return MatusConfig.idleInhibited ? "enabled" : "disabled";
    }

    target: "keepawake"
}

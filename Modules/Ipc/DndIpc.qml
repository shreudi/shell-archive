pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Do Not Disturb mode (target: "dnd").
// Controls notification suppression and popup dismissals.
IpcHandler {
    id: root

    function disable(): string {
        var err = MatusGamemodeService.checkIpcLock("dnd", "DND");
        if (err !== "")
            return err;
        MatusNotificationService.setDnd(false);
        MatusLogger.log("Ipc", "DND disabled via IPC");
        return "disabled";
    }

    function enable(): string {
        var err = MatusGamemodeService.checkIpcLock("dnd", "DND");
        if (err !== "")
            return err;
        MatusNotificationService.setDnd(true);
        MatusLogger.log("Ipc", "DND enabled via IPC");
        return "enabled";
    }

    function toggle(): string {
        var err = MatusGamemodeService.checkIpcLock("dnd", "DND");
        if (err !== "")
            return err;
        MatusNotificationService.toggleDnd();
        MatusLogger.log("Ipc", "DND toggled to " + MatusNotificationService.dndEnabled + " via IPC");
        return status();
    }

    function setEnabled(enabled: bool): string {
        var err = MatusGamemodeService.checkIpcLock("dnd", "DND");
        if (err !== "")
            return err;
        MatusNotificationService.setDnd(enabled);
        MatusLogger.log("Ipc", "DND set to " + enabled + " via IPC");
        return status();
    }

    function isEnabled(): bool {
        return MatusNotificationService.dndEnabled;
    }

    function status(): string {
        return MatusNotificationService.dndEnabled ? "enabled" : "disabled";
    }

    target: "dnd"
}

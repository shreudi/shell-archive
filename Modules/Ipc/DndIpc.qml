pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Do Not Disturb mode (target: "dnd").
// Controls notification suppression and popup dismissals.
IpcHandler {
    id: root

    function disable(): void {
        MatusNotificationService.setDnd(false);
        MatusLogger.log("Ipc", "DND disabled via IPC");
    }

    function enable(): void {
        MatusNotificationService.setDnd(true);
        MatusLogger.log("Ipc", "DND enabled via IPC");
    }

    function toggle(): void {
        MatusNotificationService.toggleDnd();
        MatusLogger.log("Ipc", "DND toggled to " + MatusNotificationService.dndEnabled + " via IPC");
    }

    function setEnabled(enabled: bool): void {
        MatusNotificationService.setDnd(enabled);
        MatusLogger.log("Ipc", "DND set to " + enabled + " via IPC");
    }

    function isEnabled(): bool {
        return MatusNotificationService.dndEnabled;
    }

    target: "dnd"
}

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for screen locking actions (target: "lock").
IpcHandler {
    id: root

    function lock(): string {
        MatusOverlays.flushOverlays();
        MatusLockService.lock();
        return "locked";
    }

    function unlock(): string {
        MatusLockService.unlock();
        return "unlocked";
    }

    function status(): string {
        return (MatusLockService.locked || MatusLockService.lockPending) ? "locked" : "unlocked";
    }

    target: "lock"
}

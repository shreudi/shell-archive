pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Services
import qs.Components.Overlays
import qs.Modules.Lockscreen

Scope {
    id: root

    // Lazy-loaded + async so the heavy PAM/ScreencopyView/WlSessionLock tree only
    // exists while locked. The GlobalShortcut + idle connection live here (outside
    // the loader) so the first lock request after destroy-on-unlock is still caught
    // — mirrors caelestia nexus's WindowFactory pattern (always-loaded wrapper,
    // destroyed-on-close content).
    MatusDestroyableLoader {
        id: lockLoader

        asynchronous: true
        initInterval: 0

        sourceComponent: LockscreenContent {}

        Connections {
            function onUnlockFinished() {
                lockLoader.active = false;
            }

            target: lockLoader.item
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "lock"
        description: "Lock screen"
        onPressed: lockLoader.toggleAs("lock")
    }

    Connections {
        function onLockRequested() {
            lockLoader.toggleAs("lock");
        }

        target: MatusIdleService
    }
}

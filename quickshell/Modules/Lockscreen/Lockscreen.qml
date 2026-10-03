pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Modules.Lockscreen

Scope {
    id: root

    // Lazy-loaded + async so the heavy PAM/ScreencopyView/WlSessionLock tree only exists while locked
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

    // The GlobalShortcut + idle connection live outside the loader
    GlobalShortcut {
        appid: "matushell"
        name: "lock"
        description: "Lock screen"
        onPressed: {
            MatusOverlays.flushOverlays();
            lockLoader.toggleAs("lock");
        }
    }

    Connections {
        function onLockRequested() {
            MatusOverlays.flushOverlays();
            lockLoader.toggleAs("lock");
        }

        target: MatusIdleService
    }
}

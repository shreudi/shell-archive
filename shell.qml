//@ pragma Env QT_SCALE_FACTOR=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
//@ pragma NativeTextRendering
//@ pragma DropExpensiveFonts
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Modules.BackgroundWidgets
import qs.Modules.Lockscreen
import qs.Modules.Osd
import qs.Modules.Polkit
import qs.Modules.ScreenCorners
import qs.Modules.UnifiedShell
import qs.Modules.Wallpaper

ShellRoot {
    LazyLoader {
        active: MatusConfig.wallpaperEnabled

        Wallpaper {}
    }

    BackgroundWidgets {}

    UnifiedShell {
        id: unifiedShell
    }

    ReservationWindows {}

    ScreenCorners {}

    Osd {
        id: osdModule

        barWindowRef: MatusOverlays.barContent
    }

    // Lockscreen: lazy-loaded + async so the heavy PAM/ScreencopyView/WlSessionLock
    // tree only exists while locked. Both triggers (GlobalShortcut + idle service)
    // live here because the Lockscreen's own GlobalShortcut was inside the lazy
    // component and couldn't catch the first lock request after destroy-on-unlock.
    MatusLazyLoader {
        id: lockLoader

        asynchronous: true
        initInterval: 0

        sourceComponent: Lockscreen {}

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

    PolkitDialog {
        id: polkitDialog
    }
}

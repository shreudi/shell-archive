//@ pragma Env QT_SCALE_FACTOR=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
//@ pragma NativeTextRendering
//@ pragma DropExpensiveFonts
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
//@ pragma DefaultEnv QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import Quickshell
import qs.Core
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

    Lockscreen {
        id: lockscreen
    }

    PolkitDialog {
        id: polkitDialog
    }
}

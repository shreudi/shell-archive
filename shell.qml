import qs.Core
import qs.Modules.Lockscreen
import qs.Modules.Osd
import qs.Modules.ScreenCorners
import qs.Modules.UnifiedShell
import Quickshell

ShellRoot {
    UnifiedShell {
        id: unifiedShell

        osd: osdModule
    }

    ReservationWindows {
    }

    ScreenCorners {
    }

    Osd {
        id: osdModule

        barWindowRef: MatusOverlays.barContent
    }

    Lockscreen {
        id: lockscreen
    }
}

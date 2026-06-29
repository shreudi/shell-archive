import qs.Core
import qs.Modules.Lockscreen
import qs.Modules.Osd
import qs.Modules.ScreenCorners
import qs.Modules.UnifiedShell
import Quickshell

ShellRoot {
    UnifiedShell {
        id: unifiedShell

        osd: osd
    }

    ReservationWindows {
    }

    ScreenCorners {
    }

    Osd {
        id: osd

        barWindowRef: MatusOverlays.barContent
    }

    Lockscreen {
        id: lockscreen
    }
}

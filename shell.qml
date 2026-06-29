import "Modules/Lockscreen"
import "Modules/Osd"
import "Modules/ScreenCorners"
import "Modules/UnifiedShell"
import Quickshell
import qs.Core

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

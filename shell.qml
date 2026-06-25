import "Modules/Drawers"
import "Modules/Lockscreen"
import "Modules/Osd"
import "Modules/ScreenCorners"
import "Modules/UnifiedShell"
import Quickshell
import qs.Core

ShellRoot {
    UnifiedShell {
        id: unifiedShell

        drawersWindow: drawers
        osd: osd
    }

    ScreenCorners {
    }

    Drawers {
        id: drawers

        barWindow: MatusOverlays.barContent
    }

    Osd {
        id: osd

        barWindowRef: MatusOverlays.barContent
    }

    Lockscreen {
        id: lockscreen
    }
}

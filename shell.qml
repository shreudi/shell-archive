import "Modules/Bar"
import "Modules/Drawers"
import "Modules/Lockscreen"
import "Modules/Osd"
import "Modules/ScreenCorners"
import "Modules/ScreenFrame"
import Quickshell

ShellRoot {
    ScreenFrame {
        barWindow: bar
        drawersWindow: drawers
    }

    ScreenCorners {
    }

    Bar {
        id: bar

        osd: osd
    }

    Drawers {
        id: drawers

        barWindow: bar
    }

    Osd {
        id: osd

        barWindowRef: bar
    }

    Lockscreen {
        id: lockscreen
    }
}

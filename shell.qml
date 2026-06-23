import "Modules/Bar"
import "Modules/Drawers"
import "Modules/Lockscreen"
import "Modules/Osd"
import "Modules/ScreenCorners"
import "Modules/ScreenFrame"
import Quickshell

ShellRoot {
    Bar {
        id: bar

        osd: osd
    }

    ScreenCorners {
    }

    ScreenFrame {
    }

    Drawers {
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

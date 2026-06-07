import "Modules/Bar"
import "Modules/Drawers"
import "Modules/Lockscreen"
import "Modules/Osd"
import "Modules/ScreenCorners"
import Quickshell

ShellRoot {
    Bar {
        id: bar
    }

    ScreenCorners {
    }

    Drawers {
        barWindow: bar
    }

    Osd {
        barWindowRef: bar
    }

    Lockscreen {
        id: lockscreen
    }
}

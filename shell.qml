import "Modules/Bar"
import "Modules/Drawers"
import "Modules/Osd"
import Quickshell

ShellRoot {
    Bar {
        id: bar
    }

    Drawers {
        barWindow: bar
    }

    Osd {
    }

}

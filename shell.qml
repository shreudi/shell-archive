import "Modules/Bar"
import "Modules/Launcher"
import "Modules/Osd"
import Quickshell

ShellRoot {
    Bar {
        id: bar
    }

    Launcher {
        barWindow: bar
    }

    Osd {
    }

}

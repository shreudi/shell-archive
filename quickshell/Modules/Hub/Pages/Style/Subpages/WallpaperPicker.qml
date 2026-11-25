pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Modules.Hub

Item {
    id: root

    Component.onCompleted: {
        const win = QsWindow.window
        if (win && win.hubState)
            win.hubState.openWallpaperPicker()
    }
}

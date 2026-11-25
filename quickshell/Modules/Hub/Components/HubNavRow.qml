pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.Hub

MatusConnectedRow {
    id: root

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)
    readonly property var _hubTone: root.effTone

    color: root.effTone.row
    active: true

    rightChildren: [
        MatusIcon {
            text: "chevron_right"
            color: root.effTone.acc
            font.pixelSize: Theming.iconSize
        }
    ]
}

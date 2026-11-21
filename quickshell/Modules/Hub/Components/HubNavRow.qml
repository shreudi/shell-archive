pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Rows
import qs.Components.Visual

MatusConnectedRow {
    id: root

    // --- Local State ---
    readonly property var _hubTone: root.effTone

    // --- Bindings ---
    color: root.effTone.row
    active: true

    rightChildren: [
        MatusIcon {
            text: "chevron_right"
            color: root.effTone.acc
            font.pixelSize: Math.round(Theming.iconSize * Theming.fontMultiplier)
        }
    ]
}

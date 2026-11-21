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
    color: root.effTone ? root.effTone.row : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    active: true

    rightChildren: [
        MatusIcon {
            text: "chevron_right"
            color: root.effTone ? root.effTone.acc : Theming.primary
            font.pixelSize: Math.round(Theming.iconSize * Theming.fontMultiplier)
        }
    ]
}

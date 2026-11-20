pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Rows
import qs.Components.Visual

MatusConnectedRow {
    id: root

    // --- Local State ---
    readonly property var _hubTone: QsWindow.window?.currentTone ?? null

    // --- Bindings ---
    color: _hubTone ? _hubTone.row : Theming.withAlpha(Theming.surface, MatusConfig.appearance.layerTransparency)
    active: true

    rightChildren: [
        MatusIcon {
            text: "chevron_right"
            color: root._hubTone ? root._hubTone.acc : Theming.primary
            font.pixelSize: Math.round(Theming.iconSize * Theming.fontMultiplier)
        }
    ]
}

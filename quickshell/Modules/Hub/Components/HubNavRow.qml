pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Components.Visual

MatusConnectedRow {
    id: root

    active: true

    rightChildren: [
        MatusIcon {
            text: "chevron_right"
            color: Theming.primary
            font.pixelSize: Math.round(Theming.iconSize * Theming.fontMultiplier)
        }
    ]
}

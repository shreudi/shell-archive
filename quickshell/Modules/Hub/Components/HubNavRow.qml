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
            font.pixelSize: Theming.iconSize
        }
    ]
}

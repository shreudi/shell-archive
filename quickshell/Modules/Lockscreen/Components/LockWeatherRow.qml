pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Compact weather line for the lockscreen: condition icon plus temperature
// and short description, floating directly over the blur (no card).
RowLayout {
    id: root

    // --- Public API ---
    property string temp: ""
    property string condition: ""
    property string icon: ""

    spacing: Math.round(8 * Theming.spacingMultiplier)

    MatusIcon {
        text: root.icon !== "" ? root.icon : "cloud"
        fill: 1
        color: Theming.surfaceOn
        font.pixelSize: Theming.iconSizeLg
        Layout.alignment: Qt.AlignVCenter
    }

    ColumnLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: 0

        MatusText {
            text: root.temp
            color: Theming.surfaceOn
            size: Theming.fontSizeLarge
            weight: MatusText.Weight.DemiBold
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        MatusText {
            visible: root.condition !== ""
            text: root.condition
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            size: Theming.fontSizeSmall
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }
}

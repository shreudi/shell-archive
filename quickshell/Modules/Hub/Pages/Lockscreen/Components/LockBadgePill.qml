pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Visual
import qs.Modules.Hub

// Pill badge overlay used on Lockscreen illustrator stages (icon + label + live value).
Rectangle {
    id: root

    property var tone: null
    property string icon: ""
    property string label: ""
    property string value: ""

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)

    implicitHeight: Math.round(22 * Theming.paddingMultiplier)
    implicitWidth: badgeRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
    radius: height / 2
    color: Theming.withAlpha(root.effTone.pill, 0.88)

    RowLayout {
        id: badgeRow

        anchors.centerIn: parent
        spacing: Math.round(4 * Theming.spacingMultiplier)

        MatusIcon {
            text: root.icon
            font.pixelSize: Math.round(12 * Theming.fontMultiplier)
            color: root.effTone.acc
        }

        MatusText {
            text: root.label + " " + root.value
            size: Theming.fontSizeSmallest
            weight: MatusText.Weight.Medium
            color: root.effTone.pillOn
        }
    }
}

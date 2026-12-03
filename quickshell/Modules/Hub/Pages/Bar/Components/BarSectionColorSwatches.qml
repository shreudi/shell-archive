pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

// Compact per-section color picker row — dots preview the resolved role
// color, the active one wears the chapter accent ring.
Row {
    id: swatches

    property var tone: null
    property string sectionColor: "surfaceContainer"
    property var roles: []

    readonly property var effTone: tone ?? QsWindow.window?.currentTone ?? null

    signal colorPicked(string role)

    spacing: Math.round(6 * Theming.spacingMultiplier)

    Repeater {
        model: swatches.roles

        delegate: Rectangle {
            id: swatchDot

            required property var modelData

            width: Math.round(18 * Theming.paddingMultiplier)
            height: width
            radius: height / 2
            color: Theming.resolveBarGroupColor(modelData.value)
            border.width: swatches.sectionColor === modelData.value ? Math.round(2 * Theming.paddingMultiplier) : 0
            border.color: swatches.effTone ? swatches.effTone.acc : Theming.primary

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: swatches.colorPicked(swatchDot.modelData.value)
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Available-widget pill grid, loaded via source URL inside BarSectionLayout's
// warm detail host. Self-contained (own ids, required-property delegates) so
// it loads safely through a Loader.
Rectangle {
    id: root

    // --- Public API ---
    property var availableWidgets: []
    property var tone: null

    // --- Local State ---
    readonly property var effTone: root.tone ?? MatusTone.activeTone ?? MatusTone.defaultTone
    readonly property var _hubTone: effTone
    readonly property int innerPad: Theming.spacing
    readonly property int pillHPad: Theming.spacingMd
    readonly property int pillVPad: Theming.spacing
    readonly property int pillSpacing: Theming.spacingSm

    // --- Signals ---
    signal widgetPicked(string id)

    // --- Bindings ---
    implicitHeight: availFlow.implicitHeight + innerPad * 2
    radius: Theming.radius
    color: root.effTone.row

    // Available widgets (wraps to new rows)
    Flow {
        id: availFlow

        anchors.fill: parent
        anchors.margins: root.innerPad
        spacing: root.pillSpacing

        Repeater {
            model: root.availableWidgets

            // Clickable "add this widget" chip
            delegate: Rectangle {
                id: pill

                required property var modelData
                readonly property string addIcon: modelData.icon
                readonly property string addName: modelData.name

                implicitWidth: addRow.implicitWidth + root.pillHPad * 2
                implicitHeight: addRow.implicitHeight + root.pillVPad * 2
                radius: Theming.radiusPill
                color: addMa.containsPress ? root.effTone.acc : addMa.containsMouse ? Theming.mix(root.effTone.on, root.effTone.surfaceContHighest, Theming.opacityHover) : root.effTone.surfaceContHighest

                Row {
                    id: addRow

                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    MatusIcon {
                        visible: pill.addIcon !== ""
                        text: pill.addIcon
                        color: addMa.containsPress ? root.effTone.accOn : root.effTone.acc
                        font.pixelSize: Theming.iconSizeSm
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    MatusText {
                        text: pill.addName
                        color: addMa.containsPress ? root.effTone.accOn : root.effTone.on
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Medium
                        elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                MouseArea {
                    id: addMa

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.widgetPicked(pill.modelData.id)
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Empty state
        MatusText {
            text: "No widgets available"
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            size: Theming.fontSizeNormal
            visible: root.availableWidgets.length === 0
        }
    }
}

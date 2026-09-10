pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Available-widget pill grid, loaded via source URL inside BarWidgetPicker's
// warm detail host. Self-contained (own ids, required-property delegates) so
// it loads safely through a Loader — see docs/components.md §5.4.
Rectangle {
    id: root

    // --- Public API ---
    property var availableWidgets: []

    // --- Local State ---
    readonly property int innerPad: Theming.spacing
    readonly property int pillHPad: Theming.spacingMd
    readonly property int pillVPad: Theming.spacing
    readonly property int pillSpacing: Theming.spacingSm

    signal widgetPicked(string id)

    // Width/height are Loader-managed; height tracks this implicitHeight.
    implicitHeight: availFlow.implicitHeight + innerPad * 2
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    // Available widgets (wraps to new rows)
    Flow {
        id: availFlow

        spacing: root.pillSpacing

        anchors {
            fill: parent
            margins: root.innerPad
        }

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
                color: addMa.containsPress ? Theming.surfaceContainerHighest : addMa.containsMouse ? Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                Row {
                    id: addRow

                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    MatusIcon {
                        visible: pill.addIcon !== ""
                        text: pill.addIcon
                        color: Theming.primary
                        font.pixelSize: Theming.iconSizeSm
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: pill.addName
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesMedium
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
        Text {
            text: "No widgets available"
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            visible: root.availableWidgets.length === 0
        }
    }
}

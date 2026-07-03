pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

Rectangle {
    id: picker

    // Populated by LayoutSection via onItemChanged — each item carries
    // _onAdd / _onClose callbacks embedded in the model data
    property var availableWidgets: []
    // Layout constants (must match LayoutSection for visual consistency)
    readonly property int _innerPad: Theming.spacing
    readonly property int _pillHPad: Theming.spacingMd
    readonly property int _pillVPad: Theming.spacing
    readonly property int _pillSpacing: Theming.spacingSm

    width: parent.width
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency + 0.1) // should not be fully transparent, otherwise the track will be invisible when the slider is disabled
    implicitHeight: availFlow.implicitHeight + _innerPad * 2

    // --- Available widgets (wraps to new rows) ---
    Flow {
        id: availFlow

        spacing: picker._pillSpacing

        anchors {
            fill: parent
            margins: picker._innerPad
        }

        Repeater {
            model: picker.availableWidgets

            // --- Clickable "add this widget" chip ---
            delegate: Rectangle {
                id: pill

                required property var modelData
                readonly property string _addIcon: modelData.icon
                readonly property string _addName: modelData.name

                implicitWidth: addRow.implicitWidth + picker._pillHPad * 2
                implicitHeight: addRow.implicitHeight + picker._pillVPad * 2
                radius: Theming.radiusPill
                color: addMa.containsPress ? Theming.surfaceContainerHighest : addMa.containsMouse ? Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency) : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)

                Row {
                    id: addRow

                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    MatusIcon {
                        visible: pill._addIcon !== ""
                        text: pill._addIcon
                        color: Theming.primary
                        font.pixelSize: Theming.iconSizeSm
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: pill._addName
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

                    property var _data: pill.modelData

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (typeof _data._onAdd === "function")
                            _data._onAdd(_data.id);
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.plainDurationShort3
                    }
                }
            }
        }

        // --- Empty state ---
        Text {
            text: "No widgets available"
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            visible: picker.availableWidgets.length === 0
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Components

MatusConnectedRect {
    id: root

    property var tone: null
    property string position: "top"

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(2)
    readonly property bool isVertical: root.position === "left" || root.position === "right"

    signal positionSelected(string position)

    Layout.fillWidth: true
    implicitHeight: contentLayout.implicitHeight + Theming.spacingLg
    color: root.effTone.row

    ColumnLayout {
        id: contentLayout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(10 * Theming.spacingMultiplier)

            MaterialShapeIcon {
                iconName: "vertical_align_center"
                iconSize: Theming.iconSize
                padding: Math.round(6 * Theming.paddingMultiplier)
                containerColor: root.effTone.acc
                iconColor: root.effTone.accOn
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingXs

                MatusText {
                    text: "Bar position"
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.DemiBold
                    color: root.effTone.on
                }

                MatusText {
                    text: "Choose an edge; the preview follows your selection"
                    size: Theming.fontSizeSmallie
                    color: root.effTone.onVariant
                }
            }
        }

        HubOptionGrid {
            Layout.fillWidth: true
            tone: root.effTone
            columns: 4
            tileHeight: Math.round(76 * Theming.paddingMultiplier)
            currentValue: root.position
            model: [
                {
                    "label": "Top",
                    "value": "top",
                    "icon": "north"
                },
                {
                    "label": "Left",
                    "value": "left",
                    "icon": "west"
                },
                {
                    "label": "Bottom",
                    "value": "bottom",
                    "icon": "south"
                },
                {
                    "label": "Right",
                    "value": "right",
                    "icon": "east"
                }
            ]
            onSelected: function (value) {
                root.positionSelected(value)
            }
        }
    }
}

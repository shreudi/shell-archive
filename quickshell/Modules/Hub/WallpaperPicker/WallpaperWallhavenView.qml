pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

Item {
    id: root

    property var tone: null
    readonly property var effTone: tone ?? HubChapters.cardTone(0)

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theming.spacingLg
        width: Math.min(parent.width - (Theming.spacingXl * 2), Math.round(520 * Theming.paddingMultiplier))

        MaterialShapeIcon {
            Layout.alignment: Qt.AlignHCenter
            shape: MaterialShape.Shape.Clover8Leaf
            restShape: MaterialShape.Shape.Clover8Leaf
            iconName: "explore"
            iconSize: Math.round(44 * Theming.fontMultiplier)
            padding: Math.round(24 * Theming.paddingMultiplier)
            containerColor: root.effTone ? root.effTone.acc : Theming.primary
            iconColor: root.effTone ? root.effTone.accOn : Theming.primaryOn
        }

        MatusText {
            Layout.alignment: Qt.AlignHCenter
            text: "Wallhaven Integration"
            size: Theming.fontSizeLarge
            weight: MatusText.Weight.Bold
            horizontalAlignment: Text.AlignHCenter
        }

        MatusText {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            text: "Browse, filter, and apply high-resolution community wallpapers directly from Wallhaven with seamless one-click downloads and instant theming."
            color: Theming.surfaceVariantOn
            size: Theming.fontSizeSmall
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: statusRow.implicitWidth + (Theming.spacingMd * 2)
            implicitHeight: Math.round(36 * Theming.paddingMultiplier)
            radius: height / 2
            color: Theming.surfaceContainerHigh

            RowLayout {
                id: statusRow

                anchors.centerIn: parent
                spacing: Theming.spacingSm

                MatusIcon {
                    text: "construction"
                    font.pixelSize: Theming.iconSizeSm
                    color: root.effTone ? root.effTone.acc : Theming.primary
                }

                MatusText {
                    text: "Under active development · Coming soon"
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Medium
                    color: Theming.surfaceOn
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

ColumnLayout {
    id: root

    // --- Public API ---
    property string name: ""
    property string subtitle: ""
    property string iconName: ""
    property bool isAdded: false
    property int subPageIdx: -1
    property var tone: null

    // --- Local State ---
    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? null
    readonly property var _hubTone: effTone

    // --- Signals ---
    signal toggleAdded
    signal openSettings

    // --- Layout & Geometry ---
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    spacing: Math.round(2 * Theming.spacingMultiplier)

    // Main widget toggle tile
    Rectangle {
        id: tileRect

        Layout.fillWidth: true
        Layout.preferredHeight: Math.round(108 * Theming.paddingMultiplier)

        topLeftRadius: Theming.radiusLg
        topRightRadius: Theming.radiusLg
        bottomLeftRadius: root.subPageIdx >= 0 ? Theming.radiusTrack : Theming.radiusLg
        bottomRightRadius: root.subPageIdx >= 0 ? Theming.radiusTrack : Theming.radiusLg

        color: root.isAdded ? (root.effTone ? Theming.withAlpha(root.effTone.acc, 0.16) : Theming.withAlpha(Theming.primaryContainer, 0.55)) : (root.effTone ? root.effTone.well : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency))
        border.width: root.isAdded ? 1.5 : 0
        border.color: root.effTone ? root.effTone.acc : Theming.primary

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        // Hover scrim
        Rectangle {
            anchors.fill: parent
            topLeftRadius: parent.topLeftRadius
            topRightRadius: parent.topRightRadius
            bottomLeftRadius: parent.bottomLeftRadius
            bottomRightRadius: parent.bottomRightRadius
            color: Theming.withAlpha(root.effTone ? root.effTone.acc : Theming.primary, tileMa.containsMouse ? Theming.opacityHover : 0)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Click ripple
        MatusRipple {
            id: tileRipple

            anchors.fill: parent
            topLeftRadius: parent.topLeftRadius
            topRightRadius: parent.topRightRadius
            bottomLeftRadius: parent.bottomLeftRadius
            bottomRightRadius: parent.bottomRightRadius
            rippleColor: root.effTone ? root.effTone.acc : Theming.primary
        }

        // Status chip ("On Desktop" / "+ Add")
        Rectangle {
            id: statusChip

            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Theming.spacingSm
            width: statusRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
            height: Math.round(22 * Theming.paddingMultiplier)
            radius: height / 2
            color: root.isAdded ? (root.effTone ? root.effTone.acc : Theming.primary) : (root.effTone ? Theming.withAlpha(root.effTone.pill, 0.95) : Theming.surfaceContainerHighest)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Row {
                id: statusRow

                anchors.centerIn: parent
                spacing: Math.round(3 * Theming.spacingMultiplier)

                MatusIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.isAdded ? "check" : "add"
                    color: root.isAdded ? (root.effTone ? root.effTone.accOn : Theming.primaryOn) : (root.effTone ? root.effTone.on : Theming.surfaceOn)
                    font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                }

                MatusText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.isAdded ? "On Desktop" : "Add"
                    size: Theming.fontSizeSmallest
                    weight: root.isAdded ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
                    color: root.isAdded ? (root.effTone ? root.effTone.accOn : Theming.primaryOn) : (root.effTone ? root.effTone.on : Theming.surfaceOn)
                }
            }
        }

        // Widget icon, title, and optional subtitle positioned below the status chip
        Item {
            anchors.top: statusChip.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.topMargin: Theming.spacingXs
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            anchors.bottomMargin: Theming.spacingMd

            Column {
                anchors.centerIn: parent
                width: parent.width
                spacing: Math.round(4 * Theming.spacingMultiplier)

                MatusIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.iconName !== ""
                    text: root.iconName
                    font.pixelSize: Theming.iconSizeLg
                    color: root.isAdded ? (root.effTone ? root.effTone.acc : Theming.primary) : (root.effTone ? Theming.withAlpha(root.effTone.on, 0.78) : Theming.surfaceVariantOn)
                }

                MatusText {
                    width: parent.width
                    text: root.name
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    color: root.effTone ? root.effTone.on : (root.isAdded ? Theming.primaryContainerOn : Theming.surfaceOn)
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                }

                MatusText {
                    visible: root.subtitle !== ""
                    width: parent.width
                    text: root.subtitle
                    size: Theming.fontSizeSmallest
                    color: root.effTone ? Theming.withAlpha(root.effTone.on, 0.72) : (root.isAdded ? Theming.withAlpha(Theming.primaryContainerOn, 0.8) : Theming.surfaceVariantOn)
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }
            }
        }

        MouseArea {
            id: tileMa

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: function (mouse) {
                tileRipple.triggerRipple(mouse.x, mouse.y)
            }
            onClicked: root.toggleAdded()
        }
    }

    // Connected bottom settings bar
    Rectangle {
        id: settingsBar

        visible: root.subPageIdx >= 0
        Layout.fillWidth: true
        Layout.preferredHeight: Math.round(34 * Theming.paddingMultiplier)

        topLeftRadius: Theming.radiusTrack
        topRightRadius: Theming.radiusTrack
        bottomLeftRadius: Theming.radiusLg
        bottomRightRadius: Theming.radiusLg

        color: root.effTone ? Theming.withAlpha(root.effTone.pill, MatusConfig.appearance.layerTransparency) : Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)

        // Hover scrim
        Rectangle {
            anchors.fill: parent
            topLeftRadius: parent.topLeftRadius
            topRightRadius: parent.topRightRadius
            bottomLeftRadius: parent.bottomLeftRadius
            bottomRightRadius: parent.bottomRightRadius
            color: Theming.withAlpha(root.effTone ? root.effTone.acc : Theming.primary, settingsMa.containsMouse ? Theming.opacityHover : 0)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Click ripple
        MatusRipple {
            id: settingsRipple

            anchors.fill: parent
            topLeftRadius: parent.topLeftRadius
            topRightRadius: parent.topRightRadius
            bottomLeftRadius: parent.bottomLeftRadius
            bottomRightRadius: parent.bottomRightRadius
            rippleColor: root.effTone ? root.effTone.acc : Theming.primary
        }

        RowLayout {
            anchors.centerIn: parent
            spacing: Theming.spacingSm

            MatusIcon {
                text: "settings"
                color: root.effTone ? Theming.withAlpha(root.effTone.on, 0.75) : Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: "Settings"
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                color: root.effTone ? Theming.withAlpha(root.effTone.on, 0.75) : Theming.surfaceVariantOn
                Layout.alignment: Qt.AlignVCenter
            }
        }

        MouseArea {
            id: settingsMa

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: function (mouse) {
                settingsRipple.triggerRipple(mouse.x, mouse.y)
            }
            onClicked: root.openSettings()
        }
    }
}

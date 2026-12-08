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
        Layout.preferredHeight: Math.round(100 * Theming.paddingMultiplier)

        topLeftRadius: Theming.radiusLg
        topRightRadius: Theming.radiusLg
        bottomLeftRadius: root.subPageIdx >= 0 ? Theming.radiusTrack : Theming.radiusLg
        bottomRightRadius: root.subPageIdx >= 0 ? Theming.radiusTrack : Theming.radiusLg

        color: root.isAdded ? (root.effTone ? root.effTone.acc : Theming.secondaryContainer) : (root.effTone ? root.effTone.well : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency))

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
            color: Theming.withAlpha(root.isAdded ? (root.effTone ? root.effTone.accOn : Theming.primaryOn) : (root.effTone ? root.effTone.acc : Theming.primary), tileMa.containsMouse ? Theming.opacityHover : 0)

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
            rippleColor: root.isAdded ? (root.effTone ? root.effTone.accOn : Theming.primaryOn) : (root.effTone ? root.effTone.acc : Theming.primary)
        }

        // Centered widget name + optional subtitle
        Column {
            anchors.centerIn: parent
            anchors.margins: Theming.spacingMd
            width: parent.width - Theming.spacingMd * 2
            spacing: 2

            MatusText {
                width: parent.width
                text: root.name
                size: Theming.fontSizeLarge
                weight: MatusText.Weight.DemiBold
                color: root.isAdded ? (root.effTone ? root.effTone.accOn : Theming.secondaryContainerOn) : (root.effTone ? root.effTone.on : Theming.surfaceOn)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.WordWrap
            }

            MatusText {
                visible: root.subtitle !== ""
                width: parent.width
                text: root.subtitle
                size: Theming.fontSizeSmall
                color: root.isAdded ? (root.effTone ? Theming.withAlpha(root.effTone.accOn, 0.8) : Theming.secondaryContainerOn) : (root.effTone ? Theming.withAlpha(root.effTone.on, 0.7) : Theming.surfaceVariantOn)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }
        }

        // Applied checkmark badge at top-right
        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Theming.spacingSm
            width: Math.round(Theming.iconCircleSize * 0.75)
            height: width
            radius: width / 2
            color: root.effTone ? root.effTone.accOn : Theming.primary
            visible: root.isAdded

            MatusIcon {
                anchors.centerIn: parent
                text: "check"
                color: root.effTone ? root.effTone.acc : Theming.primaryOn
                font.pixelSize: Theming.iconSizeSm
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

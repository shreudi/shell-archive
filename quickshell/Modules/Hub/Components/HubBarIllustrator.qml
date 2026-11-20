pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// HubBarIllustrator — Screen illustration depicting a desktop with a vertical status bar (simplified, no window).
Item {
    id: root

    // --- Public API ---
    property var tone: null
    property color frameColor: effTone ? effTone.frame : Theming.surfaceContainerLowest
    property color barColor: effTone ? Theming.withAlpha(effTone.acc, 0.30) : Theming.withAlpha(Theming.secondary, 0.28)
    property color pillColor: effTone ? effTone.acc : Theming.secondary

    // --- Local State ---
    readonly property var effTone: root.tone

    // --- Bindings ---
    implicitWidth: Math.round(150 * Theming.spacingMultiplier)
    implicitHeight: Math.round(88 * Theming.spacingMultiplier)

    // --- Child Objects ---
    // Outer display frame (tonal contrast, no border, clean screen)
    Rectangle {
        anchors.fill: parent
        radius: Math.round(14 * Theming.radiusMultiplier)
        color: root.frameColor
        border.width: Math.round(2 * Theming.paddingMultiplier)
        border.color: root.pillColor
        clip: true

        // Vertical status bar on the left edge
        Rectangle {
            id: barStrip

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: Math.round(7 * Theming.paddingMultiplier)
            width: Math.round(20 * Theming.spacingMultiplier)
            radius: Math.round(10 * Theming.radiusMultiplier)
            color: root.barColor

            // Top: Quick status dot / OS symbol
            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: Math.round(6 * Theming.paddingMultiplier)
                width: Math.round(8 * Theming.spacingMultiplier)
                height: width
                radius: width / 2
                color: root.pillColor
            }

            // Center: Workspace indicator pills (active is taller)
            Column {
                anchors.centerIn: parent
                spacing: Math.round(4 * Theming.spacingMultiplier)

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.round(8 * Theming.spacingMultiplier)
                    height: Math.round(14 * Theming.spacingMultiplier)
                    radius: Math.round(4 * Theming.radiusMultiplier)
                    color: root.pillColor
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.round(8 * Theming.spacingMultiplier)
                    height: Math.round(8 * Theming.spacingMultiplier)
                    radius: width / 2
                    color: Theming.withAlpha(root.pillColor, 0.45)
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.round(8 * Theming.spacingMultiplier)
                    height: Math.round(8 * Theming.spacingMultiplier)
                    radius: width / 2
                    color: Theming.withAlpha(root.pillColor, 0.45)
                }
            }

            // Bottom: Clock / tray status pill
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottomMargin: Math.round(6 * Theming.paddingMultiplier)
                width: Math.round(10 * Theming.spacingMultiplier)
                height: Math.round(6 * Theming.spacingMultiplier)
                radius: Math.round(3 * Theming.radiusMultiplier)
                color: Theming.withAlpha(root.pillColor, 0.65)
            }
        }
    }
}

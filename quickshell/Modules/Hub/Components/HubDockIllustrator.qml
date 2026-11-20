pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// HubDockIllustrator — Screen illustration depicting a desktop with a bottom floating dock (simplified, no window).
Item {
    id: root

    // --- Public API ---
    property var tone: null
    property color frameColor: effTone ? effTone.frame : Theming.surfaceContainerLowest
    property color dockColor: effTone ? Theming.withAlpha(effTone.acc, 0.30) : Theming.withAlpha(Theming.secondary, 0.28)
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

        // Horizontal floating dock on bottom edge
        Rectangle {
            id: dockStrip

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(7 * Theming.paddingMultiplier)
            width: Math.round(96 * Theming.spacingMultiplier)
            height: Math.round(20 * Theming.spacingMultiplier)
            radius: Math.round(10 * Theming.radiusMultiplier)
            color: root.dockColor

            Row {
                anchors.centerIn: parent
                spacing: Math.round(5 * Theming.spacingMultiplier)

                // App icon 1 (Launcher / active)
                Rectangle {
                    width: Math.round(12 * Theming.spacingMultiplier)
                    height: width
                    radius: Math.round(4 * Theming.radiusMultiplier)
                    color: root.pillColor
                }

                // App icon 2
                Rectangle {
                    width: Math.round(12 * Theming.spacingMultiplier)
                    height: width
                    radius: Math.round(4 * Theming.radiusMultiplier)
                    color: Theming.withAlpha(root.pillColor, 0.70)
                }

                // App icon 3
                Rectangle {
                    width: Math.round(12 * Theming.spacingMultiplier)
                    height: width
                    radius: Math.round(4 * Theming.radiusMultiplier)
                    color: Theming.withAlpha(root.pillColor, 0.70)
                }

                // App icon 4
                Rectangle {
                    width: Math.round(12 * Theming.spacingMultiplier)
                    height: width
                    radius: Math.round(4 * Theming.radiusMultiplier)
                    color: Theming.withAlpha(root.pillColor, 0.70)
                }

                // App icon 5
                Rectangle {
                    width: Math.round(12 * Theming.spacingMultiplier)
                    height: width
                    radius: Math.round(4 * Theming.radiusMultiplier)
                    color: Theming.withAlpha(root.pillColor, 0.45)
                }
            }
        }
    }
}

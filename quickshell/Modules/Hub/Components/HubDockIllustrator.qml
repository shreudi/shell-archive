pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// HubDockIllustrator — Screen illustration depicting a desktop with a bottom floating dock (zero borders).
Item {
    id: root

    // --- Public API ---
    property var tone: null
    property color frameColor: effTone ? effTone.frame : Theming.surfaceContainerLowest
    property color dockColor: effTone ? Theming.withAlpha(effTone.acc, 0.32) : Theming.withAlpha(Theming.secondary, 0.28)
    property color pillColor: effTone ? effTone.acc : Theming.secondary

    // --- Local State ---
    readonly property var effTone: root.tone

    // --- Bindings ---
    implicitWidth: Math.round(150 * Theming.spacingMultiplier)
    implicitHeight: Math.round(88 * Theming.spacingMultiplier)

    // --- Child Objects ---
    // Outer display frame (tonal contrast, no border)
    Rectangle {
        anchors.fill: parent
        radius: Math.round(14 * Theming.radiusMultiplier)
        color: root.frameColor
        clip: true

        // Mock window on desktop above dock
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: dockStrip.top
            anchors.margins: Math.round(8 * Theming.paddingMultiplier)
            anchors.bottomMargin: Math.round(6 * Theming.paddingMultiplier)
            radius: Math.round(8 * Theming.radiusMultiplier)
            color: root.effTone ? root.effTone.surfaceCont : Theming.withAlpha(Theming.surfaceOn, 0.07)

            // Mock window titlebar dots
            Row {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: Math.round(6 * Theming.paddingMultiplier)
                spacing: Math.round(4 * Theming.spacingMultiplier)

                Repeater {
                    model: 2

                    delegate: Rectangle {
                        width: Math.round(5 * Theming.spacingMultiplier)
                        height: width
                        radius: width / 2
                        color: root.effTone ? Theming.withAlpha(root.effTone.acc, 0.50) : Theming.withAlpha(root.pillColor, 0.45)
                    }
                }
            }
        }

        // Horizontal floating dock on bottom edge
        Rectangle {
            id: dockStrip

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(5 * Theming.paddingMultiplier)
            width: Math.round(84 * Theming.spacingMultiplier)
            height: Math.round(18 * Theming.spacingMultiplier)
            radius: Math.round(9 * Theming.radiusMultiplier)
            color: root.dockColor

            Row {
                anchors.centerIn: parent
                spacing: Math.round(5 * Theming.spacingMultiplier)

                Repeater {
                    model: 3

                    delegate: Rectangle {
                        width: Math.round(16 * Theming.spacingMultiplier)
                        height: Math.round(7 * Theming.spacingMultiplier)
                        radius: Math.round(3.5 * Theming.radiusMultiplier)
                        color: root.pillColor
                    }
                }
            }
        }
    }
}

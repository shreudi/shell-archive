pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// HubBarIllustrator — Screen illustration depicting a desktop with a vertical status bar (zero borders).
Item {
    id: root

    // --- Public API ---
    property var tone: null
    property color frameColor: effTone ? effTone.frame : Theming.surfaceContainerLowest
    property color barColor: effTone ? Theming.withAlpha(effTone.acc, 0.32) : Theming.withAlpha(Theming.secondary, 0.28)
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

        // Vertical status bar on the left edge
        Rectangle {
            id: barStrip

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: Math.round(5 * Theming.paddingMultiplier)
            width: Math.round(18 * Theming.spacingMultiplier)
            radius: Math.round(8 * Theming.radiusMultiplier)
            color: root.barColor

            Column {
                anchors.centerIn: parent
                spacing: Math.round(4 * Theming.spacingMultiplier)

                Repeater {
                    model: 3

                    delegate: Rectangle {
                        width: Math.round(8 * Theming.spacingMultiplier)
                        height: Math.round(14 * Theming.spacingMultiplier)
                        radius: Math.round(4 * Theming.radiusMultiplier)
                        color: root.pillColor
                    }
                }
            }
        }

        // Mock application window on desktop
        Rectangle {
            anchors.left: barStrip.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: Math.round(8 * Theming.paddingMultiplier)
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
    }
}

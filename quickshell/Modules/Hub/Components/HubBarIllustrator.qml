pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// HubBarIllustrator — Screen frame illustration depicting a desktop with a vertical status bar.
Item {
    id: root

    // --- Public API ---
    property color frameColor: Theming.withAlpha(Theming.surfaceContainerLowest, 0.7)
    property color borderColor: Theming.withAlpha(Theming.surfaceVariantOn, 0.3)
    property color barColor: Theming.withAlpha(Theming.secondary, 0.35)
    property color pillColor: Theming.secondary

    // --- Bindings ---
    implicitWidth: Math.round(150 * Theming.spacingMultiplier)
    implicitHeight: Math.round(88 * Theming.spacingMultiplier)

    // --- Child Objects ---
    // Outer display frame
    Rectangle {
        anchors.fill: parent
        radius: Math.round(12 * Theming.radiusMultiplier)
        color: root.frameColor
        border.width: 1.5
        border.color: root.borderColor
        clip: true

        // Vertical status bar on the left edge
        Rectangle {
            id: barStrip

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: Math.round(5 * Theming.paddingMultiplier)
            width: Math.round(16 * Theming.spacingMultiplier)
            radius: Math.round(6 * Theming.radiusMultiplier)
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
            radius: Math.round(6 * Theming.radiusMultiplier)
            color: Theming.withAlpha(root.borderColor, 0.12)
            border.width: 1
            border.color: Theming.withAlpha(root.borderColor, 0.25)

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
                        color: Theming.withAlpha(root.pillColor, 0.5)
                    }
                }
            }
        }
    }
}

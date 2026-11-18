pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// HubServicesIllustrator — Clean Android-style Quick Settings tile rect for desktop services.
// Displays a 3x2 grid of rounded squircle quick-setting icon tiles (zero borders).
Item {
    id: root

    // --- Public API ---
    property color frameColor: Theming.surfaceContainerLowest
    property color containerColor: Theming.surfaceContainerHigh
    property color activeColor: Theming.secondary
    property color activeColorOn: Theming.secondaryOn

    // --- Bindings ---
    implicitWidth: Math.round(155 * Theming.spacingMultiplier)
    implicitHeight: Math.round(88 * Theming.spacingMultiplier)

    // --- Child Objects ---
    // Outer display frame (tonal contrast, zero borders)
    Rectangle {
        anchors.fill: parent
        radius: Math.round(16 * Theming.radiusMultiplier)
        color: root.frameColor
        clip: true

        GridLayout {
            anchors.fill: parent
            anchors.margins: Math.round(8 * Theming.paddingMultiplier)
            columns: 3
            rows: 2
            columnSpacing: Math.round(6 * Theming.spacingMultiplier)
            rowSpacing: Math.round(6 * Theming.spacingMultiplier)

            // Tile 1: Night Light (Active Warm Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: Theming.withAlpha("#ffa726", 0.22)

                MatusIcon {
                    anchors.centerIn: parent
                    text: "nightlight"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: "#ffa726"
                }
            }

            // Tile 2: Game Mode (Active Accent Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: root.activeColor

                MatusIcon {
                    anchors.centerIn: parent
                    text: "sports_esports"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: root.activeColorOn
                }
            }

            // Tile 3: Keep Awake (Standby Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: root.containerColor

                MatusIcon {
                    anchors.centerIn: parent
                    text: "coffee"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: Theming.surfaceOn
                    opacity: 0.85
                }
            }

            // Tile 4: Do Not Disturb / Notifications (Standby Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: root.containerColor

                MatusIcon {
                    anchors.centerIn: parent
                    text: "notifications_paused"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: Theming.surfaceOn
                    opacity: 0.85
                }
            }

            // Tile 5: Screen Record (Active Recording Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: Theming.withAlpha("#ef5350", 0.22)

                MatusIcon {
                    anchors.centerIn: parent
                    text: "videocam"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: "#ef5350"
                }
            }

            // Tile 6: Power / Boost (Standby Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: root.containerColor

                MatusIcon {
                    anchors.centerIn: parent
                    text: "bolt"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: Theming.surfaceOn
                    opacity: 0.85
                }
            }
        }
    }
}

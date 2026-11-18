pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// HubDevicesIllustrator — Clean Android-style Quick Settings tile rect for system & devices.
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

            // Tile 1: Display (Active Accent Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: root.activeColor

                MatusIcon {
                    anchors.centerIn: parent
                    text: "desktop_windows"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: root.activeColorOn
                }
            }

            // Tile 2: Wi-Fi / Network (Active Blue Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: Theming.withAlpha("#03a9f4", 0.22)

                MatusIcon {
                    anchors.centerIn: parent
                    text: "wifi"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: "#03a9f4"
                }
            }

            // Tile 3: Bluetooth (Active Purple Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: Theming.withAlpha("#ab47bc", 0.22)

                MatusIcon {
                    anchors.centerIn: parent
                    text: "bluetooth"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: "#ab47bc"
                }
            }

            // Tile 4: Connected Devices / Peripherals (Standby Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: root.containerColor

                MatusIcon {
                    anchors.centerIn: parent
                    text: "devices"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: Theming.surfaceOn
                    opacity: 0.85
                }
            }

            // Tile 5: Audio / Sound (Active Teal Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: Theming.withAlpha("#26a69a", 0.22)

                MatusIcon {
                    anchors.centerIn: parent
                    text: "volume_up"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: "#26a69a"
                }
            }

            // Tile 6: Brightness / Display Adjust (Standby Tile)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.round(11 * Theming.radiusMultiplier)
                color: root.containerColor

                MatusIcon {
                    anchors.centerIn: parent
                    text: "brightness_medium"
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: Theming.surfaceOn
                    opacity: 0.85
                }
            }
        }
    }
}

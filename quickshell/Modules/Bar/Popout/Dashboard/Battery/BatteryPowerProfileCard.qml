pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual

// Power profile selector card: displays current profile status and segmented
// buttons to switch between Power Saver, Balanced, and Performance modes.
Rectangle {
    id: root

    // --- Public API ---
    property bool active: false

    // --- Local State ---
    readonly property string activeProfile: MatusPowerProfileService.activeProfile
    readonly property string profileIcon: root.activeProfile === "power-saver" ? "energy_savings_leaf" : root.activeProfile === "performance" ? "rocket_launch" : "airwave"
    readonly property string profileLabel: root.activeProfile === "power-saver" ? "Power Saver" : root.activeProfile === "performance" ? "Performance" : "Balanced"

    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.panelPadding
        anchors.rightMargin: Theming.panelPadding
        anchors.topMargin: Math.round(8 * Theming.paddingMultiplier)
        anchors.bottomMargin: Math.round(8 * Theming.paddingMultiplier)
        spacing: Math.round(6 * Theming.spacingMultiplier)

        // Header status row
        RowLayout {
            id: headerRow

            Layout.fillWidth: true
            spacing: Theming.spacing
            opacity: 0.0

            Item {
                Layout.fillWidth: true
            }

            MatusText {
                text: "Power Profile"
                color: Theming.surfaceOn
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
            }

            Rectangle {
                implicitWidth: Math.round(5 * Theming.fontMultiplier)
                implicitHeight: Math.round(5 * Theming.fontMultiplier)
                radius: implicitHeight / 2
                color: Theming.surfaceOn
            }

            MatusText {
                text: root.profileLabel
                color: Theming.primary
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
            }

            Item {
                Layout.fillWidth: true
            }

            RevealAnim {
                target: headerRow
                trigger: root.active
                delayBase: 120
            }
        }

        // Segmented profile picker buttons
        MatusConnectedButton {
            id: profilePicker

            Layout.alignment: Qt.AlignHCenter
            opacity: 0.0
            mode: MatusConnectedButton.Mode.TextAndIcon
            model: [
                {
                    "text": "Saver",
                    "icon": "energy_savings_leaf"
                },
                {
                    "text": "Balanced",
                    "icon": "airwave"
                },
                {
                    "text": "Perf",
                    "icon": "rocket_launch"
                }
            ]
            currentIndex: root.activeProfile === "power-saver" ? 0 : root.activeProfile === "performance" ? 2 : 1
            onSelected: index => MatusPowerProfileService.setProfile(["power-saver", "balanced", "performance"][index])

            RevealAnim {
                target: profilePicker
                trigger: root.active
                fromScale: 0.95
                delayBase: 180
            }
        }
    }
}

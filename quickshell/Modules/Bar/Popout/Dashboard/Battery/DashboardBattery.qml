pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Modules.Bar.Popout.Dashboard.Battery
import qs.Modules.Bar.Popout.PowerProfile.Components as PPC

// Full Battery & Power dashboard view:
// Top row: dynamic liquid cell hero card on the left paired with the detailed
// battery specifications card on the right (level, capacity, voltage, health,
// device). Bottom row: health fill progress pill on the left and power profile
// mode selector on the right.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var bar: null

    // --- Layout & Geometry ---
    readonly property int cardWidth: Math.round(320 * Theming.paddingMultiplier)
    readonly property int topCardHeight: Math.round(210 * Theming.paddingMultiplier)
    readonly property int bottomCardHeight: Math.round(88 * Theming.paddingMultiplier)
    readonly property int totalWidth: cardWidth * 2 + Theming.spacingMd
    readonly property int totalHeight: topCardHeight + Theming.spacingMd + bottomCardHeight

    implicitWidth: totalWidth
    implicitHeight: totalHeight

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        // Top row: Liquid cell hero + battery info card
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.topCardHeight
            spacing: Theming.spacingMd

            // Live liquid battery cell
            PPC.BatteryHeroCard {
                id: heroCard

                active: root.isOpen
                Layout.fillWidth: true
                Layout.preferredWidth: root.cardWidth
                Layout.preferredHeight: root.topCardHeight
            }

            // Detailed battery info specifications
            BatteryInfoCard {
                id: infoCard

                active: root.isOpen
                Layout.fillWidth: true
                Layout.preferredWidth: root.cardWidth
                Layout.preferredHeight: root.topCardHeight
            }
        }

        // Bottom row: Battery health fill + power profile selector
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.bottomCardHeight
            spacing: Theming.spacingMd

            // Battery health fill progress pill
            PPC.HealthFillCard {
                id: healthCard

                visible: MatusBatteryService.healthSupported
                active: root.isOpen
                Layout.fillWidth: true
                Layout.preferredWidth: root.cardWidth
                Layout.preferredHeight: root.bottomCardHeight
            }

            // Power profile selector card
            BatteryPowerProfileCard {
                id: profileCard

                visible: MatusPowerProfileService.available
                active: root.isOpen
                Layout.fillWidth: true
                Layout.preferredWidth: root.cardWidth
                Layout.preferredHeight: root.bottomCardHeight
            }
        }
    }
}

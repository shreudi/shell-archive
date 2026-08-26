pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

MatusBarPillWidget {
    id: root

    // --- Icon & State ---
    readonly property string profileIcon: {
        if (!MatusPowerProfileService.available)
            return "";

        const p = MatusPowerProfileService.activeProfile;
        if (p === "power-saver")
            return "energy_savings_leaf";

        if (p === "performance")
            return "rocket_launch";

        return "airwave";
    }
    readonly property string batteryIcon: {
        if (!MatusBatteryService.isPresent)
            return "electrical_services";

        if (MatusBatteryService.isCharging)
            return "battery_charging_full";

        if (MatusBatteryService.isFull)
            return "battery_full";

        const pct = MatusBatteryService.percentage;
        if (pct <= 10)
            return "battery_alert";

        if (pct <= 25)
            return "battery_1_bar";

        if (pct <= 50)
            return "battery_2_bar";

        if (pct <= 75)
            return "battery_3_bar";

        return "battery_4_bar";
    }
    readonly property color batteryIconColor: {
        if (!MatusBatteryService.isPresent)
            return Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint);

        if (MatusBatteryService.percentage < 20 && !MatusBatteryService.isCharging)
            return Theming.error;

        return Theming.primary;
    }
    readonly property color profileIconColor: MatusPowerProfileService.available ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

    // At high charge the bolt overlaps a full primary fill — use the fill's
    // on-color there so it doesn't melt into it
    readonly property color boltColor: MatusBatteryService.percentage > 90 ? Theming.inversePrimary : root.batteryIconColor

    // --- Layout ---
    readonly property real batteryBodyWidth: Math.round(28 * Theming.paddingMultiplier)

    onClicked: MatusOverlays.togglePowerProfile()

    // Custom battery pill with percentage text overlay.
    Item {
        id: batteryPill

        Layout.alignment: Qt.AlignVCenter
        width: MatusBatteryService.isCharging ? root.batteryBodyWidth + Math.round(6 * Theming.paddingMultiplier) : root.batteryBodyWidth + Math.round(2 * Theming.paddingMultiplier)
        height: Math.round(16 * Theming.paddingMultiplier)
        visible: MatusBatteryService.isPresent

        // Mask shape — clips fill track to rounded body only.
        Item {
            id: batteryBodyMask

            width: root.batteryBodyWidth
            height: batteryPill.height
            visible: false
            layer.enabled: true

            Rectangle {
                width: root.batteryBodyWidth
                height: batteryPill.height
                radius: Theming.radiusTrack
            }
        }

        Item {
            id: roundedBattery

            width: root.batteryBodyWidth
            height: batteryPill.height
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: batteryBodyMask
                maskSpreadAtMin: 1
                maskThresholdMin: 0.5
            }

            // Background track (unfilled portion)
            Rectangle {
                width: root.batteryBodyWidth
                height: batteryPill.height
                color: Theming.withAlpha(Theming.surfaceVariant, 0.8)
            }

            // Battery fill
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: root.batteryBodyWidth * (MatusBatteryService.percentage / 100)
                color: root.batteryIconColor

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }
        }

        // Pill border has been REMOVED here to match the flat design of the reference image.

        // Battery tip (nipple) — standalone, not part of the fill.
        Rectangle {
            id: batteryNipple

            anchors.left: roundedBattery.right
            anchors.leftMargin: Math.round(1 * Theming.paddingMultiplier)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(2 * Theming.paddingMultiplier)
            height: Math.round(6 * Theming.paddingMultiplier)
            color: Theming.withAlpha(Theming.outline, 0.5)
            radius: 1
            visible: !MatusBatteryService.isCharging
        }

        // Custom lightning bolt shape
        Shape {
            id: boltShape

            visible: MatusBatteryService.isCharging
            anchors.left: roundedBattery.right
            anchors.leftMargin: Math.round(-4 * Theming.paddingMultiplier)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(10 * Theming.paddingMultiplier)
            height: Math.round(8 * Theming.paddingMultiplier)
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap
                strokeColor: root.boltColor
                strokeWidth: Math.round(1.5 * Theming.paddingMultiplier)
                fillColor: root.boltColor

                startX: boltShape.width * 0.65
                startY: 0

                PathLine {
                    x: boltShape.width * 0.2
                    y: boltShape.height * 0.55
                }
                PathLine {
                    x: boltShape.width * 0.55
                    y: boltShape.height * 0.55
                }
                PathLine {
                    x: boltShape.width * 0.35
                    y: boltShape.height
                }
                PathLine {
                    x: boltShape.width * 0.8
                    y: boltShape.height * 0.45
                }
                PathLine {
                    x: boltShape.width * 0.45
                    y: boltShape.height * 0.45
                }
                PathLine {
                    x: boltShape.width * 0.65
                    y: 0
                }
            }
        }

        // Percentage — dual-color progress text: the portion over the fill uses
        // the fill's on-color, the portion over the track uses the track's
        // on-color, so digits stay readable while straddling the fill edge.
        Item {
            id: percentageText

            anchors.centerIn: roundedBattery
            width: percentageLabel.implicitWidth
            height: percentageLabel.implicitHeight

            Text {
                id: percentageLabel

                anchors.fill: parent
                text: MatusBatteryService.percentage
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                font.variableAxes: Theming.fontAxesBold

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }

            // Fill-covered copy, clipped exactly at the fill edge
            Item {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                clip: true
                width: Math.max(0, Math.min(parent.width, root.batteryBodyWidth * (MatusBatteryService.percentage / 100) - (root.batteryBodyWidth - percentageText.width) / 2))

                Text {
                    width: percentageText.width
                    height: percentageText.height
                    text: percentageLabel.text
                    color: Qt.colorEqual(root.batteryIconColor, Theming.error) ? Theming.errorOn : Theming.primaryOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesBold

                    Behavior on color {
                        MatusBarColorAnimation {}
                    }
                }
            }
        }
    }

    // Vertical divider between battery and profile sections.
    Item {
        Layout.alignment: Qt.AlignVCenter
        visible: MatusBatteryService.isPresent && root.profileIcon !== ""
        Layout.preferredWidth: Math.round(Theming.spacing * Theming.paddingMultiplier)
        Layout.preferredHeight: Theming.fontSizeNormal * 1.4

        Rectangle {
            anchors.centerIn: parent
            width: 1
            height: parent.height * 0.6
            color: Theming.outlineVariant
            radius: 0.5
        }
    }

    MatusIcon {
        Layout.alignment: Qt.AlignVCenter
        visible: root.profileIcon !== ""
        font.pixelSize: Theming.fontSizeNormal
        text: root.profileIcon
        color: root.profileIconColor

        Behavior on color {
            MatusBarColorAnimation {}
        }
    }
}

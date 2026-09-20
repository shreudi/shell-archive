pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

// Battery gauge + power profile icon housed in an expressive segmented pill.
// Sized with fatter Android-style battery capsule geometry.
Item {
    id: root

    // --- Public API ---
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
    readonly property color profileIconColor: MatusPowerProfileService.available ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
    readonly property color profileChipBg: MatusPowerProfileService.available ? Theming.withAlpha(Theming.primary, 0.14) : "transparent"
    readonly property color batteryIconColor: {
        if (!MatusBatteryService.isPresent)
            return Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint);

        if (MatusBatteryService.percentage < 20 && !MatusBatteryService.isCharging)
            return Theming.error;

        return Theming.primary;
    }

    // At high charge the bolt overlaps a full primary fill — use the fill's
    // on-color there so it doesn't melt into it.
    readonly property color boltColor: MatusBatteryService.percentage > 90 ? Theming.inversePrimary : root.batteryIconColor

    // --- Layout & Geometry (Android-style fatter capsule) ---
    readonly property real batteryBodyWidth: Math.round(34 * Theming.paddingMultiplier)
    readonly property real batteryBodyHeight: Math.round(20 * Theming.paddingMultiplier)
    readonly property bool hasBattery: MatusBatteryService.isPresent
    readonly property bool hasProfile: root.profileIcon !== ""
    readonly property real pad: Math.round(12 * Theming.paddingMultiplier)

    implicitWidth: pillRow.implicitWidth + pad * 2
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    // Battery gauge + power profile chip
    RowLayout {
        id: pillRow

        anchors.left: parent.left
        anchors.leftMargin: root.pad
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(6 * Theming.spacingMultiplier)

        // Custom Android-style fatter battery gauge
        Item {
            id: batteryGauge

            readonly property real gaugeWidth: MatusBatteryService.isCharging ? root.batteryBodyWidth + Math.round(6 * Theming.paddingMultiplier) : root.batteryBodyWidth + Math.round(2 * Theming.paddingMultiplier)

            visible: root.hasBattery
            Layout.preferredWidth: gaugeWidth
            Layout.preferredHeight: root.batteryBodyHeight

            // Mask shape — clips fill track to rounded capsule only.
            Item {
                id: batteryBodyMask

                width: root.batteryBodyWidth
                height: root.batteryBodyHeight
                visible: false
                layer.enabled: true

                Rectangle {
                    width: root.batteryBodyWidth
                    height: root.batteryBodyHeight
                    radius: Theming.radiusSm
                }
            }

            Item {
                id: roundedBattery

                width: root.batteryBodyWidth
                height: root.batteryBodyHeight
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
                    height: root.batteryBodyHeight
                    color: Theming.withAlpha(Theming.surfaceVariant, 0.75)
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

            // Battery tip (nipple) — standalone rounded cap on the right edge
            Rectangle {
                id: batteryNipple

                anchors.left: roundedBattery.right
                anchors.leftMargin: Math.round(1 * Theming.paddingMultiplier)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(2 * Theming.paddingMultiplier)
                height: Math.round(8 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.outline, 0.4)
                radius: 1
                visible: !MatusBatteryService.isCharging
            }

            // Custom lightning bolt shape
            Shape {
                id: boltShape

                visible: MatusBatteryService.isCharging
                anchors.left: roundedBattery.right
                anchors.leftMargin: Math.round(-6 * Theming.paddingMultiplier)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(10 * Theming.paddingMultiplier)
                height: Math.round(10 * Theming.paddingMultiplier)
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
                    font.pixelSize: Math.round(11 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesBold
                    font.features: {
                        "tnum": 1
                    }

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
                        font.pixelSize: Math.round(11 * Theming.fontMultiplier)
                        font.variableAxes: Theming.fontAxesBold
                        font.features: {
                            "tnum": 1
                        }

                        Behavior on color {
                            MatusBarColorAnimation {}
                        }
                    }
                }
            }
        }

        // Expressive power profile chip — tonal circular container reacting to active profile
        Rectangle {
            id: profileChip

            visible: root.hasProfile
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: Math.round(24 * Theming.paddingMultiplier)
            implicitHeight: Math.round(24 * Theming.paddingMultiplier)
            radius: Theming.radiusPill
            color: root.profileChipBg
            scale: mouseArea.containsMouse ? 1.06 : 1

            Behavior on color {
                MatusBarColorAnimation {}
            }

            MatusIcon {
                anchors.centerIn: parent
                font.pixelSize: Theming.iconSizeSm
                text: root.profileIcon
                color: root.profileIconColor

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: height / 2
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: MatusOverlays.togglePowerProfile()
    }
}

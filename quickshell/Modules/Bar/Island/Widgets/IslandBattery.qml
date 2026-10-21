pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

// Dynamic Island Battery glance:
// Switchable between "material" (Android-style capsule gauge with fill & nipple)
// and "simple" (Android status glyphs). Reuses MatusBatteryService.
Item {
    id: root

    // --- Public API ---
    property string batteryStyle: MatusConfig.bar.island.battery.style
    property bool showPercentage: MatusConfig.bar.island.battery.showPercentage
    readonly property bool isMaterial: batteryStyle === "material"

    // Grouping contract (MatusBarIconWidget style)
    property string groupStyle: MatusConfig.bar.island.groupStyle
    readonly property bool grouped: root.groupStyle === "segmented"
    readonly property bool ungrouped: root.groupStyle === "none"
    readonly property bool selfChrome: true

    // --- Local State ---
    readonly property int percentage: MatusBatteryService.percentage
    readonly property bool isCharging: MatusBatteryService.isCharging
    readonly property bool isFull: MatusBatteryService.isFull

    readonly property color batteryIconColor: {
        if (!MatusBatteryService.isPresent)
            return Theming.primary;

        if (root.percentage < 20 && !root.isCharging)
            return Theming.error;

        return Theming.primary;
    }

    readonly property string simpleBatteryIcon: {
        if (!MatusBatteryService.isPresent)
            return "cable";

        if (root.isCharging)
            return "bolt";

        if (root.isFull || root.percentage >= 98)
            return "battery_android_full";

        return "battery_android_" + Math.max(0, Math.min(6, Math.floor(root.percentage * 7 / 100)));
    }
    readonly property color simpleBatteryColor: root.isCharging ? Theming.primary : root.batteryIconColor

    // --- Layout & Geometry ---
    readonly property real batteryBodyWidth: Math.round(28 * Theming.paddingMultiplier)
    readonly property real batteryBodyHeight: Math.round(14 * Theming.paddingMultiplier)
    readonly property color boltColor: root.percentage > 90 ? Theming.inversePrimary : root.batteryIconColor
    readonly property int chipSize: Math.round(MatusConfig.bar.iconButtonSize * Theming.paddingMultiplier)
    // Seam clearance while riding the fused pill in segmented mode
    readonly property int padH: Math.round(8 * Theming.paddingMultiplier)
    readonly property bool chipVisible: !root.isMaterial && !root.grouped && !root.ungrouped

    implicitWidth: {
        const content = loader.item ? loader.item.implicitWidth : Math.round(30 * Theming.paddingMultiplier);
        if (root.chipVisible)
            return Math.max(content, root.chipSize);
        return root.grouped ? content + root.padH * 2 : content;
    }
    implicitHeight: root.grouped ? Theming.barPillHeight : root.chipVisible ? root.chipSize : loader.item ? loader.item.implicitHeight : Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        visible: root.chipVisible
        anchors.centerIn: parent
        width: root.chipSize
        height: width
        radius: width / 2
        color: Theming.withAlpha(Theming.primary, 0.15)
    }

    Loader {
        id: loader

        anchors.centerIn: parent
        sourceComponent: (root.isMaterial && MatusBatteryService.isPresent) ? materialBattery : simpleBattery
    }

    // Simple style: bare Android status glyph
    Component {
        id: simpleBattery

        RowLayout {
            spacing: Theming.spacingSm

            MatusIcon {
                Layout.alignment: Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                // battery_android (horizontal) glyphs need to be larger
                font.pixelSize: root.simpleBatteryIcon.startsWith("battery_android") ? Theming.iconSizeXl : Theming.iconSize
                text: root.simpleBatteryIcon
                color: root.simpleBatteryColor

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }

            MatusText {
                visible: root.showPercentage && MatusBatteryService.isPresent
                Layout.alignment: Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter
                text: root.percentage + "%"
                color: Theming.surfaceOn
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
            }
        }
    }

    // Material style: custom Android-style capsule gauge with fill & nipple
    Component {
        id: materialBattery

        Item {
            id: batteryGauge

            readonly property real gaugeWidth: root.isCharging ? root.batteryBodyWidth + Math.round(6 * Theming.paddingMultiplier) : root.batteryBodyWidth + Math.round(3 * Theming.paddingMultiplier)

            implicitWidth: gaugeWidth
            implicitHeight: root.batteryBodyHeight

            ClippingRectangle {
                id: roundedBattery

                width: root.batteryBodyWidth
                height: root.batteryBodyHeight
                radius: Theming.radiusSm
                color: Theming.withAlpha(Theming.surfaceVariant, 0.75)

                // Battery fill
                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.round(root.batteryBodyWidth * (Math.max(0, Math.min(100, root.percentage)) / 100))
                    color: root.batteryIconColor

                    Behavior on width {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }

                    Behavior on color {
                        MatusBarColorAnimation {}
                    }
                }
            }

            // Standalone nipple cap on the right edge
            Rectangle {
                id: batteryNipple

                anchors.left: roundedBattery.right
                anchors.leftMargin: Math.round(1 * Theming.paddingMultiplier)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(2 * Theming.paddingMultiplier)
                height: Math.round(6 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.outline, 0.4)
                radius: 1
                visible: !root.isCharging
            }

            // Lightning bolt shape when charging
            Shape {
                id: boltShape

                visible: root.isCharging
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

            // Percentage — dual-color progress text inside capsule
            Item {
                id: percentageText

                visible: root.showPercentage
                anchors.centerIn: roundedBattery
                width: percentageLabel.implicitWidth
                height: percentageLabel.implicitHeight

                MatusText {
                    id: percentageLabel

                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.percentage
                    color: Theming.surfaceVariantOn
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Medium
                    font.features: ({
                            "tnum": 1
                        })

                    Behavior on color {
                        MatusBarColorAnimation {}
                    }
                }

                Item {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    clip: true
                    width: Math.max(0, Math.min(parent.width, root.batteryBodyWidth * (root.percentage / 100) - (root.batteryBodyWidth - percentageText.width) / 2))

                    MatusText {
                        width: percentageText.width
                        height: percentageText.height
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: percentageLabel.text
                        color: Qt.colorEqual(root.batteryIconColor, Theming.error) ? Theming.errorOn : Theming.primaryOn
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Medium
                        font.features: ({
                                "tnum": 1
                            })

                        Behavior on color {
                            MatusBarColorAnimation {}
                        }
                    }
                }
            }
        }
    }
}

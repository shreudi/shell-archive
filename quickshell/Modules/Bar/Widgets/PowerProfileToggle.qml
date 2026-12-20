pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar
import qs.Modules.Bar.Components

// Battery + power profile widget. Two styles: "simple" (bare status glyphs,
// no containers) and "material" (Android-style capsule gauge + tonal
// shape-morphing profile chip).
MatusBarPillWidget {
    id: root

    // --- Public API ---
    readonly property bool isMaterial: MatusConfig.bar.widgets.powerProfile.style === "material"
    readonly property bool batteryOnly: MatusConfig.bar.widgets.powerProfile.batteryOnly
    readonly property bool hasBattery: MatusBatteryService.isPresent
    readonly property bool hasProfile: root.profileIcon !== ""
    readonly property bool showBattery: true
    readonly property bool showProfile: root.hasProfile && !root.batteryOnly
    readonly property bool profileOnly: !root.showBattery && root.showProfile
    readonly property bool batteryIconOnly: !root.isMaterial && !root.showProfile && (!MatusConfig.bar.widgets.powerProfile.showPercentage || !root.hasBattery)
    readonly property bool soloIcon: root.profileOnly || root.batteryIconOnly

    readonly property string profileIcon: {
        if (!MatusPowerProfileService.available)
            return ""

        const p = MatusPowerProfileService.activeProfile
        if (p === "power-saver")
            return "energy_savings_leaf"

        if (p === "performance")
            return "rocket_launch"

        return "airwave"
    }
    readonly property color profileIconColor: MatusPowerProfileService.available ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
    readonly property color profileChipBg: MatusPowerProfileService.available ? Theming.withAlpha(Theming.primary, 0.14) : "transparent"
    readonly property color batteryIconColor: {
        if (!MatusBatteryService.isPresent)
            return Theming.primary

        if (MatusBatteryService.percentage < 20 && !MatusBatteryService.isCharging)
            return Theming.error

        return Theming.primary
    }

    // Simple-style battery glyph — regular battery family, bolt while charging.
    // Widget-local (the shared service glyph stays Android-style for the island/dashboard).
    readonly property string simpleGlyph: {
        if (!MatusBatteryService.isPresent)
            return "cable"
        if (MatusBatteryService.isCharging)
            return "bolt"
        if (MatusBatteryService.isFull || MatusBatteryService.percentage >= 98)
            return "battery_full"
        return "battery_" + Math.max(0, Math.min(6, Math.floor(MatusBatteryService.percentage * 7 / 100))) + "_bar"
    }
    readonly property color simpleBatteryColor: MatusBatteryService.isCharging ? Theming.primary : root.batteryIconColor

    // --- Layout & Geometry (Android-style fatter capsule) ---
    readonly property real batteryBodyWidth: Math.round(34 * Theming.paddingMultiplier)
    readonly property real batteryBodyHeight: Math.round(20 * Theming.paddingMultiplier)

    // At high charge the bolt overlaps a full primary fill — use the fill's
    // on-color there so it doesn't melt into it.
    readonly property color boltColor: MatusBatteryService.percentage > 90 ? Theming.inversePrimary : root.batteryIconColor

    padH: root.soloIcon ? Math.max(0, Math.round((Theming.barPillHeight - root.contentWidth) / 2)) : Math.round(4 * Theming.paddingMultiplier)
    spacing: Math.round(6 * Theming.spacingMultiplier)
    visible: root.showBattery || root.showProfile
    onClicked: MatusOverlays.togglePowerProfile(root)

    // Battery indicator — style-switchable capsule gauge or bare glyph.
    // The material gauge transposes in vertical (fill bottom-up, nipple on top).
    Loader {
        active: root.showBattery
        visible: active
        Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter

        sourceComponent: (root.isMaterial && MatusBatteryService.isPresent) ? materialBattery : simpleBattery
    }

    // Profile indicator — style-switchable morphing chip or bare glyph
    Loader {
        active: root.showProfile
        visible: active
        Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter

        sourceComponent: root.isMaterial ? materialProfile : simpleProfile
    }

    // Simple battery
    Component {
        id: simpleBattery

        GridLayout {
            columns: root.orientation === BarGeometry.Orientation.Vertical ? 1 : -1
            rows: root.orientation === BarGeometry.Orientation.Vertical ? -1 : 1
            columnSpacing: Theming.spacingSm
            rowSpacing: Theming.spacingSm

            MatusIcon {
                Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Theming.iconSize
                text: root.simpleGlyph
                color: !MatusBatteryService.isPresent ? root.groupOnColor : (MatusBatteryService.percentage < 20 && !MatusBatteryService.isCharging ? Theming.error : (MatusBatteryService.isCharging ? Theming.primary : root.groupOnColor))

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }

            MatusText {
                visible: root.orientation !== BarGeometry.Orientation.Vertical && MatusConfig.bar.widgets.powerProfile.showPercentage && MatusBatteryService.isPresent
                Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter

                text: MatusBatteryService.percentage + "%"
                color: root.groupOnColor
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                features: ({
                        "tnum": 1
                    })
            }
        }
    }

    // Material battery with custom Android-style capsule
    Component {
        id: materialBattery

        Item {
            id: batteryGauge

            // Long axis is batteryBodyWidth in both orientations; short axis batteryBodyHeight.
            // Bolt ends at long + 4*pm, nipple at long + 3*pm (tip overhang: right horizontal, top vertical).
            readonly property bool v: root.orientation === BarGeometry.Orientation.Vertical
            readonly property real longAxis: MatusBatteryService.isCharging ? root.batteryBodyWidth + Math.round(4 * Theming.paddingMultiplier) : root.batteryBodyWidth + Math.round(3 * Theming.paddingMultiplier)
            // Vertical body sits below the tip overhang (tip on top, fill grows bottom-up).
            readonly property real bodyY: MatusBatteryService.isCharging ? Math.round(4 * Theming.paddingMultiplier) : Math.round(3 * Theming.paddingMultiplier)

            Layout.alignment: root.orientation === BarGeometry.Orientation.Vertical ? Qt.AlignHCenter : Qt.AlignVCenter
            implicitWidth: v ? root.batteryBodyHeight : longAxis
            implicitHeight: v ? longAxis : root.batteryBodyHeight

            ClippingRectangle {
                id: roundedBattery

                x: 0
                y: v ? batteryGauge.bodyY : 0
                width: v ? root.batteryBodyHeight : root.batteryBodyWidth
                height: v ? root.batteryBodyWidth : root.batteryBodyHeight
                radius: Theming.radiusSm
                color: Theming.withAlpha(Theming.surfaceVariant, 0.75)

                // Battery fill (left-to-right horizontal, bottom-up vertical; tip at top)
                Rectangle {
                    x: 0
                    width: v ? parent.width : parent.width * (MatusBatteryService.percentage / 100)
                    height: v ? parent.height * (MatusBatteryService.percentage / 100) : parent.height
                    y: v ? parent.height - height : 0
                    color: root.batteryIconColor

                    Behavior on color {
                        MatusBarColorAnimation {}
                    }
                }
            }

            // Battery tip (nipple) — standalone rounded cap on the tip edge
            Rectangle {
                id: batteryNipple

                x: v ? (parent.implicitWidth - width) / 2 : roundedBattery.width + Math.round(1 * Theming.paddingMultiplier)
                y: v ? batteryGauge.bodyY - Math.round(3 * Theming.paddingMultiplier) : (parent.implicitHeight - height) / 2
                width: Math.round((v ? 8 : 2) * Theming.paddingMultiplier)
                height: Math.round((v ? 2 : 8) * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.outline, 0.4)
                radius: 1
                visible: !MatusBatteryService.isCharging
            }

            // Custom lightning bolt shape (upright in both orientations, sits at the tip)
            Shape {
                id: boltShape

                visible: MatusBatteryService.isCharging
                x: v ? (parent.implicitWidth - width) / 2 : roundedBattery.width - Math.round(6 * Theming.paddingMultiplier)
                y: v ? batteryGauge.bodyY - Math.round(4 * Theming.paddingMultiplier) : (parent.implicitHeight - height) / 2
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

                visible: MatusConfig.bar.widgets.powerProfile.showPercentage
                anchors.centerIn: roundedBattery
                width: percentageLabel.implicitWidth
                height: percentageLabel.implicitHeight

                MatusText {
                    id: percentageLabel

                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: MatusBatteryService.percentage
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

                // Fill-covered copy, clipped exactly at the fill edge (left-edge
                // horizontal, bottom-edge vertical — fill is bottom-up there).
                Item {
                    x: 0
                    y: batteryGauge.v ? percentageText.height - Math.max(0, Math.min(percentageText.height, percentageText.height - Math.max(0, (roundedBattery.height - roundedBattery.height * (MatusBatteryService.percentage / 100)) - (roundedBattery.height - percentageText.height) / 2))) : 0
                    width: batteryGauge.v ? parent.width : Math.max(0, Math.min(parent.width, root.batteryBodyWidth * (MatusBatteryService.percentage / 100) - (root.batteryBodyWidth - percentageText.width) / 2))
                    height: batteryGauge.v ? Math.max(0, Math.min(percentageText.height, percentageText.height - Math.max(0, (roundedBattery.height - roundedBattery.height * (MatusBatteryService.percentage / 100)) - (roundedBattery.height - percentageText.height) / 2))) : parent.height
                    clip: true

                    MatusText {
                        y: batteryGauge.v ? -(percentageText.height - parent.height) : 0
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

    // Simple profile: bare glyph riding the group chrome
    Component {
        id: simpleProfile

        Item {
            // Profile-only mode keeps a full pill-height footprint so the
            // slot stays an even circle among the other widgets
            implicitWidth: root.profileOnly ? Theming.barPillHeight : Theming.iconSizeMd
            implicitHeight: Theming.barPillHeight

            MatusIcon {
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Theming.iconSize
                text: root.profileIcon
                color: MatusPowerProfileService.available ? root.groupOnColor : Theming.withAlpha(root.groupOnColor, Theming.opacityHint)

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }
        }
    }

    // Material profile: tonal chip whose shape morphs with the active profile —
    // calm circle for balanced, soft cookie for saver, spiky cookie for performance
    Component {
        id: materialProfile

        MaterialShape {
            id: chip

            // --- Public API ---
            // Profile-only mode: full-height circle matching other icon widgets
            property bool solo: root.profileOnly

            // --- Layout & Geometry ---
            readonly property real chipSize: solo ? Theming.barPillHeight : Math.round(26 * Theming.paddingMultiplier)

            implicitWidth: chipSize
            implicitHeight: chipSize
            shape: {
                if (chip.solo)
                    return MaterialShape.Shape.Circle

                const p = MatusPowerProfileService.activeProfile
                if (p === "power-saver")
                    return MaterialShape.Shape.Cookie6Sided

                if (p === "performance")
                    return MaterialShape.Shape.Cookie12Sided

                return MaterialShape.Shape.Circle
            }
            color: chip.solo ? "transparent" : root.profileChipBg
            animationDuration: MatusMotion.durationSlowEffects
            scale: root.hovered ? 1.06 : 1

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.SlowEffects
                }
            }

            MatusIcon {
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: chip.solo ? Theming.iconSize : Theming.iconSizeSm
                text: root.profileIcon
                color: MatusPowerProfileService.available ? root.groupOnColor : Theming.withAlpha(root.groupOnColor, Theming.opacityHint)

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }
        }
    }
}

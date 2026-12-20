pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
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

    // --- Layout & Geometry (rounded capsule with external charging bolt) ---
    readonly property real batteryBodyWidth: Math.round(32 * Theming.paddingMultiplier)
    readonly property real batteryBodyHeight: Math.round(18 * Theming.paddingMultiplier)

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

    // Material battery — shared rounded capsule gauge with external charging bolt
    Component {
        id: materialBattery

        MatusBatteryCapsule {
            percentage: MatusBatteryService.percentage
            isCharging: MatusBatteryService.isCharging
            showPercentage: MatusConfig.bar.widgets.powerProfile.showPercentage
            orientation: root.orientation
            bodyWidth: root.batteryBodyWidth
            bodyHeight: root.batteryBodyHeight
            fillColor: root.batteryIconColor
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

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

// Two-pill bar widget: battery gauge (left) + power profile icon (right).
// When no battery is present, renders only the power profile pill (original single-pill look).
// When battery is present, the pills split at the seam with 18px inner corner radii (ChromeOS style).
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
    // on-color there so it doesn't melt into it.
    readonly property color boltColor: MatusBatteryService.percentage > 90 ? Theming.inversePrimary : root.batteryIconColor

    // --- Layout & Geometry ---
    readonly property real batteryBodyWidth: Math.round(28 * Theming.paddingMultiplier)
    // Inner corner radius at the seam between the two pills (ChromeOS split style).
    readonly property real seamRadius: 2
    readonly property bool hasBattery: MatusBatteryService.isPresent
    readonly property bool hasProfile: root.profileIcon !== ""
    readonly property int pillGap: Math.round(4 * Theming.spacingMultiplier)
    // Shared interaction state so hovering/pressing either pill highlights both.
    property bool pillHovered: false
    property bool pillPressed: false
    // Asymmetric padding: outer edge gets full spacingMd, inner seam gets tighter padding.
    readonly property real padOuter: Math.round(Theming.spacingMd * Theming.paddingMultiplier)
    readonly property real padInner: Math.round(6 * Theming.paddingMultiplier)

    implicitWidth: pillRow.implicitWidth
    implicitHeight: Theming.barPillHeight
    Layout.alignment: Qt.AlignVCenter

    // Pills laid out in a RowLayout; each is a SubPill with asymmetric corner radii.
    RowLayout {
        id: pillRow

        anchors.fill: parent
        spacing: root.hasBattery && root.hasProfile ? root.pillGap : 0

        // Battery pill — left pill, visible only when a battery is present.
        SubPill {
            id: batteryPillWidget

            readonly property real gaugeWidth: MatusBatteryService.isCharging ? root.batteryBodyWidth + Math.round(6 * Theming.paddingMultiplier) : root.batteryBodyWidth + Math.round(2 * Theming.paddingMultiplier)
            readonly property real leftPad: root.padOuter
            readonly property real rightPad: root.hasProfile ? root.padInner : root.padOuter

            visible: root.hasBattery
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: gaugeWidth + leftPad + rightPad
            implicitHeight: Theming.barPillHeight
            externalHovered: root.pillHovered
            externalPressed: root.pillPressed
            // Left edge: fully rounded. Right edge: seam radius when profile pill is beside it.
            topLeftRadius: implicitHeight / 2
            bottomLeftRadius: implicitHeight / 2
            topRightRadius: root.hasProfile ? root.seamRadius : implicitHeight / 2
            bottomRightRadius: root.hasProfile ? root.seamRadius : implicitHeight / 2
            onClicked: MatusOverlays.togglePowerProfile()

            // Custom battery gauge — left-anchored with asymmetric padding.
            Item {
                id: batteryGauge

                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: batteryPillWidget.leftPad
                width: batteryPillWidget.gaugeWidth
                height: Math.round(16 * Theming.paddingMultiplier)

                // Mask shape — clips fill track to rounded body only.
                Item {
                    id: batteryBodyMask

                    width: root.batteryBodyWidth
                    height: batteryGauge.height
                    visible: false
                    layer.enabled: true

                    Rectangle {
                        width: root.batteryBodyWidth
                        height: batteryGauge.height
                        radius: Theming.radiusTrack
                    }
                }

                Item {
                    id: roundedBattery

                    width: root.batteryBodyWidth
                    height: batteryGauge.height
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
                        height: batteryGauge.height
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
        }

        // Power profile pill — right pill, visible when a profile icon is available.
        SubPill {
            id: powerPillWidget

            visible: root.hasProfile
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: Theming.fontSizeNormal + root.padInner + root.padOuter
            implicitHeight: Theming.barPillHeight
            externalHovered: root.pillHovered
            externalPressed: root.pillPressed
            // Left edge: seam radius when battery pill is beside it. Right edge: fully rounded.
            topLeftRadius: root.hasBattery ? root.seamRadius : implicitHeight / 2
            bottomLeftRadius: root.hasBattery ? root.seamRadius : implicitHeight / 2
            topRightRadius: implicitHeight / 2
            bottomRightRadius: implicitHeight / 2
            onClicked: MatusOverlays.togglePowerProfile()

            MatusIcon {
                anchors.centerIn: parent
                // Optical nudge for the asymmetric seam padding — segmented pill only;
                // standalone pill has symmetric geometry and stays truly centered.
                anchors.horizontalCenterOffset: root.hasBattery ? -1.5 : 0
                font.pixelSize: Theming.fontSizeNormal
                text: root.profileIcon
                color: root.profileIconColor

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }
        }
    }

    // Reusable pill background with per-corner radii, hover/press overlay, ripple, and click.
    component SubPill: Item {
        id: pill

        // --- Public API ---
        property real topLeftRadius: height / 2
        property real topRightRadius: height / 2
        property real bottomLeftRadius: height / 2
        property real bottomRightRadius: height / 2
        // Shared hover/press state forwarded from the root so both pills respond together.
        property bool externalHovered: false
        property bool externalPressed: false
        // Exposed so the root can check which pills are hovered when clearing shared state.
        readonly property alias containsMouse: pillMa.containsMouse
        readonly property real stateOpacity: (pillMa.containsPress || externalPressed) ? Theming.opacityPress : (pillMa.containsMouse || externalHovered) ? Theming.opacityHover : 0

        signal clicked

        // Background
        Rectangle {
            anchors.fill: parent
            topLeftRadius: pill.topLeftRadius
            topRightRadius: pill.topRightRadius
            bottomLeftRadius: pill.bottomLeftRadius
            bottomRightRadius: pill.bottomRightRadius
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
        }

        // Hover / press colour overlay
        Rectangle {
            anchors.fill: parent
            topLeftRadius: pill.topLeftRadius
            topRightRadius: pill.topRightRadius
            bottomLeftRadius: pill.bottomLeftRadius
            bottomRightRadius: pill.bottomRightRadius
            color: Theming.withAlpha(Theming.surfaceOn, pill.stateOpacity)

            Behavior on color {
                ColorAnimation {
                    duration: Theming.plainDurationShort3
                }
            }
        }

        MatusRipple {
            anchors.fill: parent
            topLeftRadius: pill.topLeftRadius
            topRightRadius: pill.topRightRadius
            bottomLeftRadius: pill.bottomLeftRadius
            bottomRightRadius: pill.bottomRightRadius
        }

        MouseArea {
            id: pillMa

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.pillHovered = true
            onExited: root.pillHovered = batteryPillWidget.containsMouse || powerPillWidget.containsMouse
            onPressed: function (mouse) {
                root.pillPressed = true;
                // Walk siblings to find the MatusRipple and trigger it.
                for (let i = 0; i < pill.children.length; i++) {
                    const c = pill.children[i];
                    if (typeof c.triggerRipple === "function") {
                        c.triggerRipple(mouse.x, mouse.y);
                        break;
                    }
                }
            }
            onReleased: root.pillPressed = false
            onClicked: pill.clicked()
        }
    }
}

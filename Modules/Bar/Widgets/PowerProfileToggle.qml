pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Components.Visual

MatusBarPillWidget {
    id: root

    readonly property string _profileIcon: {
        if (!MatusPowerProfileService.available)
            return "";

        var p = MatusPowerProfileService.activeProfile;
        // power saver icon
        if (p === "power-saver")
            return "energy_savings_leaf";

        // performance icon
        if (p === "performance")
            return "rocket_launch";

        // balance icon
        return "cable";
    }
    readonly property string _batteryIcon: {
        if (!MatusBatteryService.isPresent)
            return "electrical_services";

        if (MatusBatteryService.isCharging)
            return "battery_charging_full";

        if (MatusBatteryService.isFull)
            return "battery_full";

        var pct = MatusBatteryService.percentage;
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
    readonly property color _batteryIconColor: {
        if (!MatusBatteryService.isPresent)
            return Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint);

        if (MatusBatteryService.percentage < 20 && !MatusBatteryService.isCharging)
            return Theming.error;

        if (MatusBatteryService.isCharging)
            return Theming.secondary;

        return MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary;
    }
    readonly property color _profileIconColor: MatusPowerProfileService.available ? (MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

    visible: MatusBatteryService.isPresent || MatusPowerProfileService.available
    onClicked: MatusOverlays.togglePowerProfile()

    // Custom battery pill with text overlay (no mask cut-out)
    Item {
        id: batteryPill

        Layout.alignment: Qt.AlignVCenter
        width: Math.round(36 * Theming.paddingMultiplier)
        height: Math.round(16 * Theming.paddingMultiplier)
        visible: MatusBatteryService.isPresent

        // Battery body shape mask — clips track + fill to rounded body only
        Item {
            id: batteryBodyMask

            width: Math.round(32 * Theming.paddingMultiplier)
            height: batteryPill.height
            visible: false
            layer.enabled: true

            Rectangle {
                width: Math.round(32 * Theming.paddingMultiplier)
                height: batteryPill.height
                radius: Theming.radiusTrack
            }
        }

        // Battery body (track + fill) masked to rounded shape
        Item {
            id: roundedBattery

            width: Math.round(32 * Theming.paddingMultiplier)
            height: batteryPill.height
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: batteryBodyMask
                maskSpreadAtMin: 1
                maskThresholdMin: 0.5
            }

            Rectangle {
                width: Math.round(32 * Theming.paddingMultiplier)
                height: batteryPill.height
                color: Theming.outline
            }

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.round(32 * Theming.paddingMultiplier) * (MatusBatteryService.percentage / 100)
                color: root._batteryIconColor

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.motionDurationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }
            }
        }

        // Battery tip (nipple) — standalone, not part of fill
        Rectangle {
            anchors.left: parent.left
            anchors.leftMargin: Math.round(33 * Theming.paddingMultiplier)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(2 * Theming.paddingMultiplier)
            height: Math.round(6 * Theming.paddingMultiplier)
            color: Theming.outline
            radius: 1
        }

        // Percentage only — properly centered, no Row
        Text {
            visible: !MatusBatteryService.isCharging
            anchors.verticalCenter: parent.verticalCenter
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: Math.round(-1 * Theming.paddingMultiplier)
            width: Math.round(32 * Theming.paddingMultiplier)
            height: parent.height
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.family: Theming.fontFamily
            font.pixelSize: Math.round(11 * Theming.fontMultiplier)
            font.variableAxes: Theming.fontAxesBold
            text: MatusBatteryService.percentage
            color: Theming.primaryOn
        }

        // Bolt + percentage when charging
        Row {
            visible: MatusBatteryService.isCharging
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: Math.round(-1 * Theming.paddingMultiplier)
            spacing: 0

            MatusIcon {
                font.pixelSize: Math.round(10 * Theming.fontMultiplier)
                text: "bolt"
                color: Theming.primaryOn
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                font.family: Theming.fontFamily
                font.pixelSize: Math.round(11 * Theming.fontMultiplier)
                font.variableAxes: Theming.fontAxesBold
                text: MatusBatteryService.percentage
                color: Theming.primaryOn
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // Vertical divider between battery and profile sections
    Item {
        Layout.alignment: Qt.AlignVCenter
        visible: MatusBatteryService.isPresent && root._profileIcon !== ""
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
        visible: root._profileIcon !== ""
        font.pixelSize: Theming.fontSizeNormal
        text: root._profileIcon
        color: root._profileIconColor

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }
}

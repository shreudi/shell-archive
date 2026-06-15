import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components

MatusPillBarWidget {
    // ---

    id: root

    property var powerProfile: null
    property var toggleFn: null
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

        if (MatusBatteryService.status === "Discharging" && MatusBatteryService.percentage < 20)
            return Theming.error;

        if (MatusBatteryService.isFull)
            return Theming.tertiary;

        if (MatusBatteryService.isCharging)
            return Theming.secondary;

        return Theming.primary;
    }
    readonly property color _profileIconColor: MatusPowerProfileService.available ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

    visible: MatusBatteryService.isPresent || MatusPowerProfileService.available
    onClicked: root.toggleFn ? root.toggleFn() : (root.powerProfile && root.powerProfile.toggle())

    Text {
        Layout.alignment: Qt.AlignVCenter
        font.family: Theming.fontFamilyIcon
        font.pixelSize: Theming.fontSizeNormal
        text: root._batteryIcon
        color: root._batteryIconColor

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        visible: MatusBatteryService.isPresent
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmallie
        text: MatusBatteryService.percentage + "%"
        color: root._batteryIconColor
        font.weight: Theming.fontWeightDemiBold

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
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

    Text {
        Layout.alignment: Qt.AlignVCenter
        visible: root._profileIcon !== ""
        font.family: Theming.fontFamilyIcon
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

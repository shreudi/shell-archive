import QtQuick
import QtQuick.Effects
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

        if (MatusBatteryService.percentage < 20 && !MatusBatteryService.isCharging)
            return Theming.error;

        return Theming.primary;
    }
    readonly property color _profileIconColor: MatusPowerProfileService.available ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

    visible: MatusBatteryService.isPresent || MatusPowerProfileService.available
    onClicked: root.toggleFn ? root.toggleFn() : (root.powerProfile && root.powerProfile.toggle())

    // Custom Android-style battery pill
    Item {
        id: batteryPill

        Layout.alignment: Qt.AlignVCenter
        width: Math.round(36 * Theming.paddingMultiplier)
        height: Math.round(16 * Theming.paddingMultiplier)
        visible: MatusBatteryService.isPresent
        clip: true

        // 1. Sharp shape definition containing the battery body and tip
        Item {
            id: batteryShapeMask

            width: Math.round(36 * Theming.paddingMultiplier)
            height: Math.round(16 * Theming.paddingMultiplier)
            visible: false
            layer.enabled: true

            Rectangle {
                width: Math.round(32 * Theming.paddingMultiplier)
                height: Math.round(16 * Theming.paddingMultiplier)
                radius: Theming.radiusTrack
            }

            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: Math.round(33 * Theming.paddingMultiplier)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(2 * Theming.paddingMultiplier)
                height: Math.round(6 * Theming.paddingMultiplier)
                radius: 1
            }
        }

        // 2. The text/icon mask specifying what to cut out of the battery fill
        Item {
            id: textMask

            width: Math.round(36 * Theming.paddingMultiplier)
            height: Math.round(16 * Theming.paddingMultiplier)
            visible: false
            layer.enabled: true

            RowLayout {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: Math.round(-1 * Theming.paddingMultiplier)
                // abit more compact when charging, since the bolt icon is big
                spacing: MatusBatteryService.isCharging ? Math.round(-1.0 * Theming.paddingMultiplier) : 0

                Text {
                    visible: MatusBatteryService.isCharging
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Math.round(10 * Theming.fontMultiplier)
                    font.weight: Theming.fontWeightBold
                    text: "bolt"
                    color: "black"
                }

                Text {
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(10 * Theming.fontMultiplier)
                    font.weight: Theming.fontWeightBold
                    text: MatusBatteryService.percentage + (MatusBatteryService.isCharging ? "" : "%")
                    color: "black"
                }
            }
        }

        // 3. Rendered battery with text cut out
        Item {
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: textMask
                maskInverted: true
                maskSpreadAtMin: 1
                maskThresholdMin: 0.5
            }

            // Under this, we have the battery elements (track, fill, tip) masked to shape
            Item {
                id: roundedBattery

                anchors.fill: parent
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: batteryShapeMask
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
                }

                // Battery background track
                Rectangle {
                    width: Math.round(32 * Theming.paddingMultiplier)
                    height: Math.round(16 * Theming.paddingMultiplier)
                    color: Theming.outline
                }

                // Battery charge fill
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

                // Battery tip (nipple)
                Rectangle {
                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(33 * Theming.paddingMultiplier)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(2 * Theming.paddingMultiplier)
                    height: Math.round(6 * Theming.paddingMultiplier)
                    color: Theming.outline
                }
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

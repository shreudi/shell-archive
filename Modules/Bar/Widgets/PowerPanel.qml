import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core
import qs.Services

Item {
    id: root

    property var powerPanel: null
    property var toggleFn: null
    readonly property real s: Theming.paddingMultiplier
    readonly property int padH: Math.round(Theming.spacingMd * s)
    readonly property int padV: Math.round(Theming.spacingSm * s)
    readonly property real _stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0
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

    implicitWidth: row.implicitWidth + padH * 2
    implicitHeight: row.implicitHeight + padV * 2
    Layout.alignment: Qt.AlignVCenter
    visible: MatusBatteryService.isPresent || MatusPowerProfileService.available

    Rectangle {
        id: bg

        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.surfaceContainerHighest
    }

    Rectangle {
        anchors.fill: parent
        radius: bg.radius
        color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, root._stateOpacity)

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }

        }

    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: bg.radius
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Math.round(Theming.spacingSm * root.s)
        z: 1

        Text {
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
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
            visible: MatusBatteryService.isPresent
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSize
            text: MatusBatteryService.percentage + "%"
            color: root._batteryIconColor
            font.bold: true

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }

            }

        }

        Item {
            visible: MatusBatteryService.isPresent && root._profileIcon !== ""
            implicitWidth: Math.round(Theming.spacing * root.s)
            implicitHeight: row.height

            Rectangle {
                anchors.centerIn: parent
                width: 1
                height: parent.height * 0.6
                color: Theming.outlineVariant
                radius: 0.5
            }

        }

        Text {
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSize
            text: root._profileIcon
            color: root._profileIconColor
            visible: root._profileIcon !== ""

            Behavior on color {
                ColorAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }

            }

        }

    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function(mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: root.toggleFn ? root.toggleFn() : (root.powerPanel && root.powerPanel.toggle())
    }

}

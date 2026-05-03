import QtQuick
import qs.Common
import qs.Widgets
import qs.Services

Item {
    id: root

    property string section: ""
    property var parentScreen: null

    readonly property color iconColor: BatteryService.isLowBattery
        ? Theme.error
        : BatteryService.isCharging
            ? Theme.primary
            : Theme.textSecondary

    implicitWidth: row.implicitWidth + Theme.spacingM
    implicitHeight: Theme.widgetHeight

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingXS

        MatusIcon {
            iconName: BatteryService.getBatteryIcon()
            iconSize: 18
            color: root.iconColor
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: BatteryService.batteryLevel + "%"
            font.family: Theme.defaultFontFamily
            font.pixelSize: Theme.fontSizeBody
            font.weight: Font.Medium
            color: root.iconColor
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MatusStateLayer {
        anchors.fill: parent
        stateColor: root.iconColor
        cornerRadius: Theme.cornerRadiusSmall
        tooltipText: BatteryService.batteryStatus + (BatteryService.isCharging ? " — " + BatteryService.formatTimeRemaining() : "")
        tooltipSide: "bottom"
    }
}

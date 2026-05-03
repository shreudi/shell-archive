import QtQuick
import qs.Common
import qs.Widgets
import qs.Services

Item {
    id: root

    property string section: ""
    property var parentScreen: null

    readonly property string displayName: NetworkService.isWifiConnected
        ? NetworkService.wifiName
        : NetworkService.isWired
            ? (NetworkService.wiredName.length > 0 ? NetworkService.wiredName : "Ethernet")
            : "Disconnected"

    readonly property color textColor: (NetworkService.isWifiConnected || NetworkService.isWired)
        ? Theme.textPrimary
        : Theme.textHint

    implicitWidth: row.implicitWidth + Theme.spacingM
    implicitHeight: Theme.widgetHeight

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingXS

        MatusIcon {
            iconName: NetworkService.networkIcon
            iconSize: 18
            color: root.textColor
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.displayName
            font.family: Theme.defaultFontFamily
            font.pixelSize: Theme.fontSizeBody
            font.weight: Font.Medium
            color: root.textColor
            elide: Text.ElideRight
            maximumLineCount: 1
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MatusStateLayer {
        anchors.fill: parent
        stateColor: Theme.textPrimary
        cornerRadius: Theme.cornerRadiusSmall
        tooltipText: root.displayName
        tooltipSide: "bottom"
    }
}

import QtQuick
import qs.Common
import qs.Widgets

Item {
    id: root

    property string section: ""
    property var parentScreen: null

    implicitWidth: timeText.implicitWidth + Theme.spacingXS
    implicitHeight: Theme.widgetHeight

    Text {
        id: timeText
        text: Clock.timeString
        font.family: Theme.defaultFontFamily
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Medium
        color: Theme.textPrimary
        anchors.centerIn: parent
    }
}

import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string iconName: ""
    property string text: ""
    property bool showIcon: true
    property bool showText: true
    readonly property real leftMargin: 14
    readonly property real rightMargin: 16

    implicitHeight: 50
    implicitWidth: rowLayout.implicitWidth + leftMargin + rightMargin
    radius: height / 2
    color: Theming.withAlpha(Theming.surfaceContainer, 0.85)

    RowLayout {
        id: rowLayout

        anchors.fill: parent
        anchors.leftMargin: root.leftMargin
        anchors.rightMargin: root.rightMargin
        spacing: 8

        Text {
            visible: root.showIcon && root.iconName !== ""
            text: root.iconName
            color: Theming.surfaceOn
            font.family: Theming.fontFamilyIcon
            font.pixelSize: 22
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            visible: root.showText && root.text !== ""
            text: root.text
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSize
            font.bold: true
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
        }

    }

}

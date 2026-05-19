import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string iconName: "bedtime"
    property string text: "10s"

    implicitWidth: 240
    implicitHeight: 50
    radius: height / 2
    color: Theming.withAlpha(Theming.surfaceContainer, 0.85)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 16
        spacing: 8

        Text {
            text: root.iconName
            color: Theming.surfaceOn
            font.family: Theming.fontFamilyIcon
            font.pixelSize: 22
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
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

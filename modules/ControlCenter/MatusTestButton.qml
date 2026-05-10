import QtQuick
import qs.Core

Rectangle {
    id: root

    property string label: ""

    signal clicked()

    width: 70
    height: 28
    implicitWidth: width
    implicitHeight: height
    radius: 8
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1

    Text {
        anchors.centerIn: parent
        text: root.label
        color: Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSm
        font.bold: true
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.clicked()
    }

}

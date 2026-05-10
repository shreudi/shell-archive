import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property bool active: false

    signal clicked()

    width: 32
    height: 32
    radius: 16
    color: active ? Theming.primaryContainer : Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1

    Text {
        anchors.centerIn: parent
        text: "settings"
        color: active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
        font.family: Theming.fontFamilyIcon
        font.pixelSize: Theming.fontSize
        font.bold: true
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }

}

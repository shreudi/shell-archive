import QtQuick
import qs.Core

Rectangle {
    id: root

    property bool checked: false

    signal toggled()

    width: 44
    height: 24
    radius: 12
    color: root.checked ? Theming.primary : Theming.outlineVariant

    Rectangle {
        width: 18
        height: 18
        radius: 9
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? (parent.width - width - 3) : 3
        color: root.checked ? Theming.primaryOn : Theming.surfaceOn

        Behavior on x {
            NumberAnimation {
                duration: Theming.animDurationShort
            }

        }

    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

}

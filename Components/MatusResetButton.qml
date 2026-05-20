import QtQuick
import qs.Core

Rectangle {
    id: root

    property bool isModified: false
    property bool showCursor: false

    signal clicked()

    width: Math.round(Theming.iconCircleSize * 0.75)
    height: Math.round(Theming.iconCircleSize * 0.75)
    radius: Math.round(Theming.iconCircleSize * 0.375)
    color: ma.containsMouse ? Theming.surfaceContainerHighest : "transparent"
    visible: root.isModified
    opacity: visible ? (ma.containsMouse ? 1 : Theming.opacityHint) : 0

    Text {
        anchors.centerIn: parent
        text: "restart_alt"
        color: Theming.surfaceVariantOn
        font.family: Theming.fontFamilyIcon
        font.pixelSize: Theming.fontSize
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.showCursor ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Theming.plainDurationShort3
        }

    }

}

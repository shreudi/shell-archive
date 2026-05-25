import QtQuick
import Quickshell
import qs.Core

Rectangle {
    id: root

    property string iconText: ""
    property color normalColor: Theming.surfaceOn
    property color hoverColor: Theming.primary
    property var onClickedAction: null
    property var onRestoreFocus: null

    signal clicked()

    width: 70
    height: 70
    radius: width / 2
    color: Theming.withAlpha(Theming.surface, hoverMA.containsMouse ? 0.4 : 0.2)
    border.color: hoverMA.containsMouse ? Theming.withAlpha(hoverColor, 0.7) : Theming.withAlpha(Theming.outline, 0.4)
    border.width: 2

    Text {
        anchors.centerIn: parent
        font.family: Theming.fontFamilyIcon
        font.pixelSize: Theming.iconSizeLg
        text: root.iconText
        color: hoverMA.containsMouse ? root.hoverColor : root.normalColor

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort4
            }

        }

    }

    MouseArea {
        id: hoverMA

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.onClickedAction)
                root.onClickedAction();

            if (root.onRestoreFocus)
                root.onRestoreFocus();

        }
    }

    Behavior on color {
        ColorAnimation {
            duration: Theming.plainDurationShort4
        }

    }

    Behavior on border.color {
        ColorAnimation {
            duration: Theming.plainDurationShort4
        }

    }

}

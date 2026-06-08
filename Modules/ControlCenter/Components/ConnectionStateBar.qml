import QtQuick
import qs.Core

Rectangle {
    id: root

    property bool isError: false
    property bool active: false
    property string statusText: ""

    visible: statusText !== ""
    anchors.bottom: parent.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.margins: Theming.spacingMd
    height: connectingRow.height + Theming.spacingSm
    radius: Theming.radius
    color: Theming.surfaceContainerHighest
    opacity: visible ? 1 : 0
    z: 1

    Behavior on opacity {
        NumberAnimation {
            duration: Theming.plainDurationMedium1
        }
    }

    Row {
        id: connectingRow

        anchors.centerIn: parent
        spacing: Theming.spacingSm

        Text {
            id: statusIcon

            text: {
                if (root.isError)
                    return "error";

                if (!root.active)
                    return "check_circle";

                return "sync";
            }
            color: root.isError ? Theming.error : Theming.primary
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.iconSizeSm
            anchors.verticalCenter: parent.verticalCenter

            RotationAnimator {
                id: statusAnimator

                target: statusIcon
                running: root.active
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 1000
                onRunningChanged: {
                    if (!running) {
                        statusIcon.rotation = 0;
                    }
                }
            }
        }

        Text {
            text: root.statusText
            color: root.isError ? Theming.error : Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmallie
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}

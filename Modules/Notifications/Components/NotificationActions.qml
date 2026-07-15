import QtQuick
import qs.Core

Row {
    id: root

    property var notifData: null
    readonly property bool isCritical: root.notifData && root.notifData.isCritical
    readonly property color btnColor: isCritical ? Theming.withAlpha(Theming.errorContainerOn, 0.15) : Theming.secondaryContainer
    readonly property color labelColor: isCritical ? Theming.errorContainerOn : Theming.secondaryContainerOn

    visible: notifData && notifData.actions && notifData.actions.length > 0
    spacing: Theming.spacingSm

    Repeater {
        model: root.notifData && root.notifData.actions ? root.notifData.actions.length : 0

        Rectangle {
            id: actionBtn

            property var action: root.notifData.actions[index]
            readonly property real _stateOpacity: actionArea.containsPress ? Theming.opacityPress : actionArea.containsMouse ? Theming.opacityHover : 0

            height: Theming.rowHeightSlim * 0.7
            radius: Theming.radiusPill
            color: root.btnColor
            implicitWidth: actionLabel.implicitWidth + Theming.spacingMd * 2

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: Theming.withAlpha(root.labelColor, actionBtn._stateOpacity)

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.plainDurationShort2
                    }
                }
            }

            Text {
                id: actionLabel

                anchors.centerIn: parent
                text: parent.action ? parent.action.text : ""
                color: root.labelColor
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
            }

            MouseArea {
                id: actionArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (parent.action)
                        parent.action.invoke();
                }
            }
        }
    }
}

import QtQuick
import qs.Core

Row {
    id: root

    property var notifData: null

    visible: notifData && notifData.actions && notifData.actions.length > 0
    spacing: Theming.spacingSm

    Repeater {
        model: root.notifData && root.notifData.actions ? root.notifData.actions.length : 0

        Rectangle {
            property var action: root.notifData.actions[index]

            height: Theming.rowHeightSlim * 0.7
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
            implicitWidth: actionLabel.implicitWidth + Theming.spacingMd * 2

            Text {
                id: actionLabel

                anchors.centerIn: parent
                text: parent.action ? parent.action.text : ""
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (parent.action)
                        parent.action.invoke();

                }
            }

        }

    }

}

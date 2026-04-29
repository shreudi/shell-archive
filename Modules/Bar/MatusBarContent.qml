import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Bar

Item {
    id: root

    anchors.fill: parent

    Item {
        id: horizontalStack
        anchors.fill: parent
        visible: !barWindow.isVertical

        WorkspaceSwitcher {
            id: wsSwitcher
            anchors {
                left: parent.left
                verticalCenter: parent.verticalCenter
            }
            screenName: barWindow.modelData.name
            widgetHeight: Theme.widgetHeight
        }

        Item {
            id: centerSection
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                bottom: parent.bottom
            }
            width: childrenRect.width

            Text {
                id: clockText
                text: Clock.timeString
                font.family: Theme.defaultFontFamily
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.Medium
                color: Theme.textPrimary
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Item {
            id: rightSection
            anchors {
                right: parent.right
                top: parent.top
                bottom: parent.bottom
            }
            width: childrenRect.width

            Text {
                text: Clock.dateString
                font.family: Theme.defaultFontFamily
                font.pixelSize: Theme.fontSizeBody
                color: Theme.textSecondary
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    Item {
        id: verticalStack
        anchors.fill: parent
        visible: barWindow.isVertical

        WorkspaceSwitcher {
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            screenName: barWindow.modelData.name
            widgetHeight: Theme.widgetHeight
        }

        Column {
            anchors {
                horizontalCenter: parent.horizontalCenter
                verticalCenter: parent.verticalCenter
            }
            spacing: Theme.spacingS

            Text {
                text: Clock.timeString
                font.family: Theme.defaultFontFamily
                font.pixelSize: Theme.fontSizeBody
                color: Theme.textPrimary
            }

            Text {
                text: Clock.dateString
                font.family: Theme.defaultFontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textSecondary
            }
        }
    }
}

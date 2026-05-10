import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property string iconName: ""
    property bool active: false

    signal toggleClicked
    signal mainClicked

    function isOverToggle(mouse) {
        if (!togglePill)
            return false
        const local = mapToItem(togglePill, mouse.x, mouse.y)
        return local.x >= 0 && local.y >= 0 && local.x <= togglePill.width && local.y <= togglePill.height
    }

    height: 44
    implicitHeight: height
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingMd
        z: 1

        Rectangle {
            width: 32
            height: 32
            radius: 16
            color: root.active ? Theming.primaryContainer : Theming.surfaceContainerHighest

            Text {
                anchors.centerIn: parent
                text: root.iconName
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.fontSizeSm
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
            }

            Text {
                text: root.subtitle
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                elide: Text.ElideRight
            }
        }

            Rectangle {
                id: togglePill
                width: 48
                height: 26
                radius: 13
                color: root.active ? Theming.primary : Theming.outlineVariant

            Rectangle {
                width: 20
                height: 20
                radius: 10
                anchors.verticalCenter: parent.verticalCenter
                x: root.active ? (parent.width - width - 3) : 3
                color: root.active ? Theming.primaryOn : Theming.surfaceOn
                Behavior on x { NumberAnimation { duration: 120 } }
            }

            MouseArea {
                anchors.fill: parent
                propagateComposedEvents: true
                onClicked: root.toggleClicked()
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        propagateComposedEvents: true
        onPressed: {
            if (root.isOverToggle(mouse))
                mouse.accepted = false
        }
        onClicked: {
            if (root.isOverToggle(mouse))
                return
            root.mainClicked()
        }
    }
}

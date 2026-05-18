import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string iconName: "volume_up"
    property real value: 0
    property bool muted: false

    implicitWidth: 400
    implicitHeight: 50
    radius: height / 2
    color: Theming.withAlpha(Theming.surfaceContainer, 0.85)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 16
        spacing: 8

        Text {
            text: root.muted && root.iconName.indexOf("volume") === 0 ? "volume_off" : root.iconName
            color: Theming.surfaceOn
            font.family: Theming.fontFamilyIcon
            font.pixelSize: 22
            Layout.alignment: Qt.AlignVCenter
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 8
            radius: 4
            color: Theming.withAlpha(Theming.surfaceVariant, 0.4)

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: root.muted ? 0 : parent.width * Math.min(root.value / 100, 1)
                radius: parent.radius
                color: Theming.primary

                Behavior on width {
                    NumberAnimation {
                        duration: Theming.animDurationShort
                    }

                }

            }

        }

        Text {
            text: root.muted && root.iconName.indexOf("volume") === 0 ? "Mute" : Math.round(root.value) + "%"
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSm
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: 32
            horizontalAlignment: Text.AlignRight
        }

    }

}

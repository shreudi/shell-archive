import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string iconName: ""
    property real value: 0
    property string label: ""
    property bool showIcon: true
    property bool showLabel: true

    implicitWidth: 400
    implicitHeight: 50
    radius: height / 2
    color: Theming.withAlpha(Theming.surfaceContainer, Theming.opacityOsBg)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

        Text {
            visible: root.showIcon && root.iconName !== ""
            text: root.iconName
            color: Theming.surfaceOn
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSizeXxl
            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: Theming.spacingSm
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 8
            radius: Theming.radiusTrack
            color: Theming.withAlpha(Theming.surfaceVariant, Theming.opacityScrim)

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * Math.max(0, Math.min(root.value, 1))
                radius: parent.radius
                color: Theming.primary

                Behavior on width {
                    NumberAnimation {
                        duration: Theming.plainDurationShort3
                    }

                }

            }

        }

        Text {
            visible: root.showLabel && root.label !== ""
            text: root.label
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSize
            font.bold: true
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: implicitWidth
            horizontalAlignment: Text.AlignHCenter
        }

    }

}

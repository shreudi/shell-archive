import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string iconName: ""
    property string text: ""
    property bool active: false
    property bool showIcon: true
    property bool showText: true
    property int textAlignment: Text.AlignLeft
    property real buttonHeight: 40
    signal clicked()

    implicitHeight: root.buttonHeight
    radius: Theming.radius
    color: root.active ? Theming.primaryContainer : (ma.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh)
    border.color: root.active ? Theming.primary : Theming.outlineVariant
    border.width: 1

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

        Text {
            visible: root.showIcon && root.iconName !== ""
            text: root.iconName
            color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
            font.family: Theming.fontFamilyIcon
            font.pixelSize: 16
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            visible: root.showText && root.text !== ""
            text: root.text
            color: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSize
            font.bold: true
            Layout.fillWidth: true
            elide: Text.ElideRight
            horizontalAlignment: root.textAlignment
        }

    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

}

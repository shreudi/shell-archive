import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string iconName: ""
    property string iconActiveName: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool showIconCircle: true
    signal clicked()

    default property alias contentChildren: contentSlot.data

    width: parent.width
    height: 48
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingMd

        Rectangle {
            visible: root.showIconCircle
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            radius: 16
            color: root.active ? Theming.primaryContainer : Theming.surfaceContainerHighest

            Text {
                anchors.centerIn: parent
                text: root.active && root.iconActiveName !== "" ? root.iconActiveName : root.iconName
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: 16
            }

        }

        Text {
            visible: !root.showIconCircle && root.iconName !== ""
            text: root.active && root.iconActiveName !== "" ? root.iconActiveName : root.iconName
            color: Theming.primary
            font.family: Theming.fontFamilyIcon
            font.pixelSize: 16
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Text {
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                visible: root.subtitle !== ""
                text: root.subtitle
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

        }

        RowLayout {
            id: contentSlot

            Layout.alignment: Qt.AlignVCenter
            spacing: Theming.spacingSm
        }

    }

    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: root.clicked()
    }

}

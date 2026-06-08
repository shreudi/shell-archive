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
    default property alias contentChildren: contentSlot.data

    width: parent.width
    height: Theming.rowHeightTall
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingLg
        anchors.rightMargin: Theming.spacingLg
        spacing: Theming.spacingMd

        Rectangle {
            visible: root.showIconCircle
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: Theming.iconCircleSize
            Layout.preferredHeight: Theming.iconCircleSize
            radius: Theming.iconCircleSize / 2
            color: root.active ? Theming.primaryContainer : Theming.surfaceContainerHighest

            Text {
                width: parent.width
                height: parent.height
                text: root.active && root.iconActiveName !== "" ? root.iconActiveName : root.iconName
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeSm
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        Text {
            visible: !root.showIconCircle && root.iconName !== ""
            text: root.active && root.iconActiveName !== "" ? root.iconActiveName : root.iconName
            color: root.active ? Theming.primary : Theming.surfaceVariantOn
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.iconSizeSm
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: Theming.fontWeightDemiBold
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                visible: root.subtitle !== ""
                text: root.subtitle
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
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
}

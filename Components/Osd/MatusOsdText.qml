import QtQuick
import qs.Core

Rectangle {
    id: root

    property string iconName: ""
    property string text: ""
    property bool showIcon: true
    property bool showText: true
    readonly property real _paddingHorizontal: Math.round(18 * Theming.paddingMultiplier)
    readonly property real _paddingVertical: Math.round(10 * Theming.paddingMultiplier)
    readonly property real _iconTextSpacing: Theming.spacing

    implicitHeight: contentRow.implicitHeight + _paddingVertical * 2
    implicitWidth: contentRow.implicitWidth + _paddingHorizontal * 2
    radius: height / 2
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.baseTransparency)

    Row {
        id: contentRow

        anchors.centerIn: parent
        spacing: root._iconTextSpacing

        Text {
            id: iconText

            visible: root.showIcon && root.iconName !== ""
            text: root.iconName
            color: Theming.primary
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.fontSizeTitle
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            id: labelText

            visible: root.showText && root.text !== ""
            text: root.text
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.weight: Theming.fontWeightDemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}

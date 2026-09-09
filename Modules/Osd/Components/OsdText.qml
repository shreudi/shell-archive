pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    property string iconName: ""
    property string text: ""
    property bool showIcon: true
    property bool showText: true

    // --- Local State ---
    readonly property real paddingHorizontal: Math.round(18 * Theming.paddingMultiplier)
    readonly property real paddingVertical: Math.round(10 * Theming.paddingMultiplier)
    readonly property real iconTextSpacing: Theming.spacing

    implicitHeight: contentRow.implicitHeight + paddingVertical * 2
    implicitWidth: contentRow.implicitWidth + paddingHorizontal * 2
    radius: height / 2
    color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.baseTransparency)

    Row {
        id: contentRow

        anchors.centerIn: parent
        spacing: root.iconTextSpacing

        MatusIcon {
            visible: root.showIcon && root.iconName !== ""
            text: root.iconName
            color: Theming.primary
            font.pixelSize: Theming.fontSizeTitle
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            visible: root.showText && root.text !== ""
            text: root.text
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesDemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}

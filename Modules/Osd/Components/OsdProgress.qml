pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Sliders
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    property string iconName: ""
    property real value: 0
    property string label: ""
    property bool showIcon: true
    property bool showLabel: true

    // Raw-pixel panel size convention
    implicitWidth: 400
    implicitHeight: 50
    radius: height / 2
    color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.baseTransparency)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

        MatusIcon {
            visible: root.showIcon && root.iconName !== ""
            text: root.iconName
            color: Theming.surfaceOn
            font.pixelSize: Theming.fontSizeTitle
            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: Theming.spacingSm
        }

        MatusSlider {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            value: root.value
            variant: MatusSlider.Variant.XXS
            leftPadding: 0
            rightPadding: 0
            topPadding: 0
            bottomPadding: 0
        }

        Text {
            visible: root.showLabel && root.label !== ""
            text: root.label
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesDemiBold
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: implicitWidth
            horizontalAlignment: Text.AlignHCenter
        }
    }
}

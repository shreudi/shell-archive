pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Sliders
import qs.Components.Visual

// Progress OSD component for Volume, Brightness, and Battery indicators:
// Reused by both standalone OsdPanelWindow and DynamicIsland rest state.
Rectangle {
    id: root

    // --- Public API ---
    property string iconName: ""
    property real value: 0
    property string label: ""
    property bool showIcon: true
    property bool showLabel: true

    implicitWidth: Math.round(360 * Theming.paddingMultiplier)
    implicitHeight: Theming.barHeight
    radius: height / 2
    color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.baseTransparency)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingLg
        anchors.rightMargin: Theming.spacingLg
        spacing: Theming.spacingSm

        MatusIcon {
            visible: root.showIcon && root.iconName !== ""
            text: root.iconName
            color: Theming.surfaceOn
            font.pixelSize: Theming.fontSizeTitle
            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: Theming.spacingXs
        }

        MatusSlider {
            value: root.value
            variant: MatusSlider.Variant.XXS
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            leftPadding: 0
            rightPadding: 0
            topPadding: 0
            bottomPadding: 0
        }

        MatusText {
            visible: root.showLabel && root.label !== ""
            text: root.label
            size: Theming.fontSizeNormal
            weight: MatusText.Weight.DemiBold
            color: Theming.surfaceOn
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: Math.round(38 * Theming.paddingMultiplier)
            horizontalAlignment: Text.AlignRight
        }
    }
}

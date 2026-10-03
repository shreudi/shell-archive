pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Text OSD component for Network, Bluetooth, Keyboard locks, and Layout:
// Reused by both standalone OsdPanelWindow and DynamicIsland rest state.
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

    implicitWidth: contentRow.implicitWidth + paddingHorizontal * 2
    implicitHeight: Theming.barHeight
    radius: height / 2
    color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.baseTransparency)

    Row {
        id: contentRow

        anchors.centerIn: parent
        spacing: Theming.spacing

        MatusIcon {
            visible: root.showIcon && root.iconName !== ""
            text: root.iconName
            color: Theming.primary
            font.pixelSize: Theming.iconSizeLg
            anchors.verticalCenter: parent.verticalCenter
        }

        MatusText {
            visible: root.showText && root.text !== ""
            text: root.text
            color: Theming.surfaceOn
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}

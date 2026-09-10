pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Pill-top list header for CC device lists ("Wi-Fi Networks", "Bluetooth
// Devices", "Devices") with an optional bottom-anchored scan progress rail
// and optional tap-to-rescan click handling.
ClippingRectangle {
    id: root

    // --- Public API ---
    property string label: ""
    property bool interactive: false
    property bool showProgress: false

    signal clicked

    // --- Layout & Geometry ---
    Layout.fillWidth: true
    implicitHeight: 50 * Theming.paddingMultiplier
    color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.layerTransparency)
    topLeftRadius: height / 2
    topRightRadius: height / 2
    bottomLeftRadius: Theming.radiusSm
    bottomRightRadius: Theming.radiusSm

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theming.spacingLg
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
    }

    MatusLoadingIndicator {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        running: root.showProgress
    }

    // Hover overlay when interactive
    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
        visible: root.interactive && headerMa.containsMouse

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    MouseArea {
        id: headerMa

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: root.interactive
        onClicked: root.clicked()
    }
}

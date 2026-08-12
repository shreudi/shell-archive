pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Core

FloatingWindow {
    id: root

    default property alias contentData: contentItem.data

    // --- Public API ---
    property color surfaceColor: Theming.surfaceContainer
    property real cornerRadius: Theming.radiusLg
    property bool enableShadow: true

    color: "transparent"
    surfaceFormat.opaque: false

    // Background separated from content so the MultiEffect shadow doesn't distort content.
    Rectangle {
        id: bgRect

        anchors.fill: parent
        color: root.surfaceColor
        opacity: MatusConfig.baseTransparency
        radius: root.cornerRadius
        layer.enabled: root.enableShadow
        layer.smooth: true

        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
            shadowBlur: Theming.shellShadowBlur
            shadowVerticalOffset: Theming.shellShadowOffsetY
            shadowHorizontalOffset: Theming.shellShadowOffsetX
        }
    }

    Item {
        id: contentItem

        property bool disablePopupTransparency: true

        anchors.fill: parent
    }
}

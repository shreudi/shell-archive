import QtQuick
import qs.Core
import qs.Components.Visual

// Shared bar chrome — background, hover/press state layer, and ripple.
// Dumb visuals only: the owner (pill shell, group container, bespoke widget)
// supplies input state via hovered/pressed and calls triggerRipple from its
// own MouseArea. Per-corner radius overrides exist for group seams and win
// per corner over the uniform radius.
Item {
    id: root

    // --- Public API ---
    property color bgColor: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    property bool hovered: false
    property bool pressed: false
    property real radius: Theming.radiusPill
    property real topLeftRadius: radius
    property real topRightRadius: radius
    property real bottomLeftRadius: radius
    property real bottomRightRadius: radius
    // Widgets that draw no ripple today (weather, monitor) opt out entirely.
    property bool rippleEnabled: true
    // 1px separator used by the segmented group mode
    property color borderColor: "transparent"
    property int borderWidth: 0

    // Hover / press tint — the standard pill-family state layer
    readonly property color stateColor: Theming.withAlpha(Theming.surfaceOn, root.pressed ? Theming.opacityPress : root.hovered ? Theming.opacityHover : 0)

    function triggerRipple(x, y) {
        ripple.triggerRipple(x, y);
    }

    Rectangle {
        anchors.fill: parent
        color: root.bgColor
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
    }

    Rectangle {
        anchors.fill: parent
        color: root.stateColor
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius

        Behavior on color {
            MatusBarColorAnimation {}
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: root.borderWidth
        border.color: root.borderColor
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
    }

    MatusRipple {
        id: ripple

        visible: root.rippleEnabled
        anchors.fill: parent
        cornerRadius: root.radius
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
    }
}

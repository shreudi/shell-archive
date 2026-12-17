import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Rows

// Row background for launcher lists: connected M3E cards in Material style,
// flat transparent rows with a translucent pill highlight in Simple (Spotlight) style.
MatusConnectedRect {
    id: root

    property int index: -1
    property int currentIndex: -1
    property bool selected: root.index >= 0 && root.index === root.currentIndex
    property bool hovered: false
    property bool pressed: false
    property bool groupFirst: false
    property bool groupLast: false

    readonly property bool _simple: MatusConfig.launcher.style === "simple"
    readonly property bool _isolated: root.selected || root.hovered
    readonly property bool _afterSelected: root.index >= 0 && root.currentIndex >= 0 && (root.index - 1) === root.currentIndex
    readonly property bool _beforeSelected: root.index >= 0 && root.currentIndex >= 0 && (root.index + 1) === root.currentIndex

    anchors.fill: parent
    connected: !root._simple
    standaloneRadius: Math.min(root.height / 2, Theming.radiusLg)
    first: root._simple ? false : (root._isolated || root.groupFirst || root._afterSelected)
    last: root._simple ? false : (root._isolated || root.groupLast || root._beforeSelected)
    isPressed: root._simple ? false : root.pressed
    color: {
        if (root._simple) {
            if (root.selected && root.enabled)
                return Theming.withAlpha(Theming.surfaceOn, 0.12)
            if (root.pressed && root.enabled)
                return Theming.withAlpha(Theming.surfaceOn, 0.16)
            if (root.hovered && root.enabled)
                return Theming.withAlpha(Theming.surfaceOn, 0.06)
            return "transparent"
        }
        if (root.selected && root.enabled)
            return Theming.primary
        if (root.pressed && root.enabled)
            return Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
        if (root.hovered && root.enabled)
            return Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
        return Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    }

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }
}

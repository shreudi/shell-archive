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
    property real maxRadius: Theming.radiusLg

    readonly property bool accentSelected: root.selected && !root._simple
    readonly property color primaryTextColor: root.accentSelected ? Theming.primaryOn : Theming.surfaceOn
    readonly property color secondaryTextColor: root.accentSelected ? Theming.withAlpha(Theming.primaryOn, Theming.opacitySecondary) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
    readonly property color iconColor: root.accentSelected ? Theming.primaryOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)

    readonly property bool _simple: MatusConfig.launcher.style === "simple"
    readonly property bool _isolated: root.selected || root.hovered
    readonly property bool _afterSelected: root.index >= 0 && root.currentIndex >= 0 && (root.index - 1) === root.currentIndex
    readonly property bool _beforeSelected: root.index >= 0 && root.currentIndex >= 0 && (root.index + 1) === root.currentIndex

    anchors.fill: parent
    connected: !root._simple
    standaloneRadius: Math.min(root.height / 2, root.maxRadius)
    first: root._simple ? false : (root._isolated || root.groupFirst || root._afterSelected)
    last: root._simple ? false : (root._isolated || root.groupLast || root._beforeSelected)
    isPressed: root._simple ? false : root.pressed
    color: {
        if (root._simple) {
            if (root.selected && root.enabled)
                return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress)
            if (root.pressed && root.enabled)
                return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress + Theming.opacityHover)
            if (root.hovered && root.enabled)
                return Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)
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

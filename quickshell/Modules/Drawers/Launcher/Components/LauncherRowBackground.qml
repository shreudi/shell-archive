import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Rows

// Connected-card background for launcher list rows: rounds outer group ends,
// isolates selected/hovered rows into full pills (splitting adjacent rows), and
// animates corner/color transitions.
MatusConnectedRect {
    id: root

    property int index: -1
    property int currentIndex: -1
    property bool selected: root.index >= 0 && root.index === root.currentIndex
    property bool hovered: false
    property bool pressed: false
    property bool groupFirst: false
    property bool groupLast: false

    readonly property bool _isolated: root.selected || root.hovered
    readonly property bool _afterSelected: root.index >= 0 && root.currentIndex >= 0 && (root.index - 1) === root.currentIndex
    readonly property bool _beforeSelected: root.index >= 0 && root.currentIndex >= 0 && (root.index + 1) === root.currentIndex

    anchors.fill: parent
    first: root._isolated || root.groupFirst || root._afterSelected
    last: root._isolated || root.groupLast || root._beforeSelected
    isPressed: root.pressed
    color: {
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

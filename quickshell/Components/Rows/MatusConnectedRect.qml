import QtQuick
import Quickshell
import qs.Core
import qs.Components.Animations

Rectangle {
    id: root

    property bool first: false
    property bool last: false
    // Standalone (non-group) rows keep the plain card radius instead of
    // group rounding.
    property bool connected: true
    property real standaloneRadius: root.radius > 0 ? root.radius : Theming.radius
    property var tone: null
    property bool isPressed: false
    property real effectiveRadius: root.radius > 0 ? root.radius : Theming.radiusLg

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? null
    readonly property var _hubTone: effTone
    readonly property real pressRadius: Math.min(root.height / 2, root.effectiveRadius)

    // Standardized disabled affordance for the whole row family — rows dim
    // as one unit; embedded controls must not add their own opacity dimming
    // or it compounds.
    opacity: root.enabled ? 1.0 : Theming.opacityDisabled
    topLeftRadius: root.isPressed ? root.pressRadius : (root.connected ? (root.first ? root.effectiveRadius : Theming.radiusTrack) : root.standaloneRadius)
    topRightRadius: root.isPressed ? root.pressRadius : (root.connected ? (root.first ? root.effectiveRadius : Theming.radiusTrack) : root.standaloneRadius)
    bottomLeftRadius: root.isPressed ? root.pressRadius : (root.connected ? (root.last ? root.effectiveRadius : Theming.radiusTrack) : root.standaloneRadius)
    bottomRightRadius: root.isPressed ? root.pressRadius : (root.connected ? (root.last ? root.effectiveRadius : Theming.radiusTrack) : root.standaloneRadius)
    color: root.effTone ? root.effTone.row : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    Behavior on topLeftRadius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Behavior on topRightRadius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Behavior on bottomLeftRadius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Behavior on bottomRightRadius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }
}

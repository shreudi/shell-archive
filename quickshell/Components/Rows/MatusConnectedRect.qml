import QtQuick
import Quickshell
import qs.Core
import qs.Components.Animations

Rectangle {
    id: root

    // --- Public API ---
    property bool first: false
    property bool last: false
    // Standalone (non-group) rows keep the plain card radius instead of
    // group rounding.
    property bool connected: true
    property real standaloneRadius: Theming.radius
    property var tone: null

    // --- Local State ---
    readonly property var effTone: root.tone ?? MatusTone.activeTone ?? MatusTone.defaultTone
    readonly property var _hubTone: effTone
    readonly property bool hasTone: root.tone !== null || MatusTone.activeTone !== null
    readonly property real effectiveRadius: root.first && root.last ? root.height / 2 : Theming.radiusLg

    // --- Bindings ---
    // Standardized disabled affordance for the whole row family — rows dim
    // as one unit; embedded controls must not add their own opacity dimming
    // or it compounds.
    opacity: root.enabled ? 1.0 : Theming.opacityDisabled
    topLeftRadius: root.connected ? (root.first ? root.effectiveRadius : Theming.radiusTrack) : root.standaloneRadius
    topRightRadius: root.connected ? (root.first ? root.effectiveRadius : Theming.radiusTrack) : root.standaloneRadius
    bottomLeftRadius: root.connected ? (root.last ? root.effectiveRadius : Theming.radiusTrack) : root.standaloneRadius
    bottomRightRadius: root.connected ? (root.last ? root.effectiveRadius : Theming.radiusTrack) : root.standaloneRadius
    color: root.hasTone ? root.effTone.row : Theming.withAlpha(Theming.surface, MatusConfig.appearance.layerTransparency)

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

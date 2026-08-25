import QtQuick
import qs.Core

Rectangle {
    id: root

    // --- Public API ---
    property bool first: false
    property bool last: false
    // Standalone (non-group) rows keep the plain card radius instead of
    // group rounding.
    property bool connected: true

    // --- Local State ---
    readonly property real effectiveRadius: root.first && root.last ? root.height / 2 : Theming.radiusLg

    // --- Bindings ---
    // Standardized disabled affordance for the whole row family — rows dim
    // as one unit; embedded controls must not add their own opacity dimming
    // or it compounds.
    opacity: root.enabled ? 1.0 : Theming.opacityDisabled
    topLeftRadius: root.connected ? (root.first ? root.effectiveRadius : Theming.radiusTrack) : Theming.radius
    topRightRadius: root.connected ? (root.first ? root.effectiveRadius : Theming.radiusTrack) : Theming.radius
    bottomLeftRadius: root.connected ? (root.last ? root.effectiveRadius : Theming.radiusTrack) : Theming.radius
    bottomRightRadius: root.connected ? (root.last ? root.effectiveRadius : Theming.radiusTrack) : Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    Behavior on topLeftRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on topRightRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on bottomLeftRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on bottomRightRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }
}

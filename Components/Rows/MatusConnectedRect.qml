import QtQuick
import qs.Core

Rectangle {
    id: root

    // --- Public API ---
    property bool first: false
    property bool last: false

    // --- Layout & Geometry ---
    readonly property real _effectiveRadius: {
        if (root.first && root.last) {
            return root.height / 2;
        }
        return Theming.radiusLg;
    }

    topLeftRadius: root.first ? root._effectiveRadius : Theming.radiusTrack
    topRightRadius: root.first ? root._effectiveRadius : Theming.radiusTrack
    bottomLeftRadius: root.last ? root._effectiveRadius : Theming.radiusTrack
    bottomRightRadius: root.last ? root._effectiveRadius : Theming.radiusTrack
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

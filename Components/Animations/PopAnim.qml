import QtQuick
import qs.Core

// Text pop-in entrance preset: opacity fade (slow effects) paired with a
// springy scale settle (fast spatial), staggered by a speed-scaled delay.
// Hosts call reset() to restore the pre-entrance state, then start() — the
// warm-loader restart pattern (see DashboardClock / SystemMonitor cards).
SequentialAnimation {
    id: root

    // --- Public API ---
    property Item target: null
    property int delayBase: 0
    property real fromScale: 0.9

    function reset() {
        stop();
        target.opacity = 0.0;
        target.scale = fromScale;
    }

    PauseAnimation {
        duration: Theming.scaledMs(root.delayBase)
    }

    ParallelAnimation {
        NumberAnimation {
            target: root.target
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: Theming.motionDurationSlowEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveSlowEffects
        }

        NumberAnimation {
            target: root.target
            property: "scale"
            to: 1.0
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }
}

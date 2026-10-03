import QtQuick
import qs.Core

// Slide-in entrance preset: opacity fade (slow effects) paired with a
// horizontal Translate settle (fast spatial, decel). The offset sign sets the
// entry direction — negative slides in from the left, positive from the right.
// Hosts call reset() to restore the pre-entrance state, then start().
SequentialAnimation {
    id: root

    // --- Public API ---
    property Item target: null
    property Translate slide: null
    property real offset: 0
    property int delayBase: 0

    function reset() {
        stop();
        target.opacity = 0.0;
        if (slide)
            slide.x = offset;
    }

    PauseAnimation {
        duration: MatusMotion.scaledMs(root.delayBase)
    }

    ParallelAnimation {
        NumberAnimation {
            target: root.target
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: MatusMotion.durationSlowEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveSlowEffects
        }

        NumberAnimation {
            target: root.slide
            property: root.slide ? "x" : ""
            to: 0
            duration: (root.slide !== null && root.offset !== 0) ? MatusMotion.durationFastSpatial : 0
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveStandardDecel
        }
    }
}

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
        slide.x = offset;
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
            target: root.slide
            property: "x"
            to: 0
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.plainEasingStandardDecel
        }
    }
}

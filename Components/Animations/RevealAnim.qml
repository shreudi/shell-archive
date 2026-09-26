import QtQuick
import qs.Core

// Trigger-driven entrance preset: replays a staggered fade + scale settle +
// optional Translate slide every time `trigger` flips true, and auto-resets
// while false so the next reveal always animates. Drives dashboard tab
// switches and mode flips — no manual reset()/start() wiring needed. The
// offset sign sets the entry direction — negative enters from the left/top,
// positive from the right/bottom.
SequentialAnimation {
    id: root

    // --- Public API ---
    property Item target: null
    property bool trigger: false
    property Translate slide: null
    property bool vertical: false
    property real offset: 0
    property real fromScale: 1.0
    property int delayBase: 0

    function reset() {
        stop();
        if (target) {
            target.opacity = 0.0;
            target.scale = fromScale;
        }
        if (slide) {
            if (vertical)
                slide.y = offset;
            else
                slide.x = offset;
        }
    }

    onTriggerChanged: {
        stop();
        if (trigger)
            start();
        else
            reset();
    }

    // Cold construction while already triggered: the open edge may not arrive
    // after synchronous incubation (same safety net as the warm-loader restart
    // pattern — see StopwatchTab). Reset always runs first — initial binding
    // evaluation fires no change signal, so targets would otherwise sit at
    // full opacity until the deferred start, flashing before the reveal.
    Component.onCompleted: {
        reset();
        if (trigger)
            Qt.callLater(start);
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
            target: root.target
            property: "scale"
            from: root.fromScale
            to: 1.0
            duration: root.fromScale !== 1.0 ? MatusMotion.durationFastSpatial : 0
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        NumberAnimation {
            target: root.slide
            property: root.slide ? (root.vertical ? "y" : "x") : ""
            from: root.offset
            to: 0
            duration: (root.slide !== null && root.offset !== 0) ? MatusMotion.durationFastSpatial : 0
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveStandardDecel
        }
    }
}

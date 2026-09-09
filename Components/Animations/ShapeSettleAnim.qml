import QtQuick
import qs.Core

// M3 shape settle entrance preset: a long expressive scale spring paired with
// a rotation decel (~1120ms base — longer than any house motion token, so it
// stays a raw scaled value). Set rotating: false for scale-only hosts; the
// rotation leg collapses to zero duration. Hosts call reset() to restore the
// pre-entrance state, then start().
SequentialAnimation {
    id: root

    // --- Public API ---
    property Item target: null
    property int delayBase: 80
    property int settleBase: 1120
    property real fromScale: 0.8
    property real fromRotation: -15
    property bool rotating: true

    function reset() {
        stop();
        target.scale = fromScale;
        if (rotating)
            target.rotation = fromRotation;
    }

    PauseAnimation {
        duration: MatusMotion.scaledMs(root.delayBase)
    }

    ParallelAnimation {
        NumberAnimation {
            target: root.target
            property: "scale"
            to: 1.0
            duration: MatusMotion.scaledMs(root.settleBase)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        NumberAnimation {
            target: root.target
            property: "rotation"
            to: 0
            duration: root.rotating ? MatusMotion.scaledMs(root.settleBase) : 0
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveStandardDecel
        }
    }
}

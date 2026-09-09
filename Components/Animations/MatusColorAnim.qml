import QtQuick
import qs.Core

ColorAnimation {
    id: root

    duration: MatusMotion.durationSlowEffects
    easing.bezierCurve: MatusMotion.curveSlowEffects
    easing.type: Easing.BezierSpline
}

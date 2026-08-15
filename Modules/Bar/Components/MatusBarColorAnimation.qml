import QtQuick
import qs.Core

// Preset color transition — the standard fast-effects curve used by bar widgets.
ColorAnimation {
    duration: Theming.motionDurationFastEffects
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theming.motionCurveFastEffects
}

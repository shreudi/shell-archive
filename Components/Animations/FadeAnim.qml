import QtQuick
import qs.Core

// Fade-in entrance preset: opacity-only reveal (slow effects) after a
// speed-scaled stagger delay — the lightest entrance for secondary text.
// Hosts call reset() to restore the pre-entrance state, then start().
SequentialAnimation {
    id: root

    // --- Public API ---
    property Item target: null
    property int delayBase: 0

    function reset() {
        stop();
        target.opacity = 0.0;
    }

    PauseAnimation {
        duration: Theming.scaledMs(root.delayBase)
    }

    NumberAnimation {
        target: root.target
        property: "opacity"
        from: 0.0
        to: 1.0
        duration: Theming.motionDurationSlowEffects
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.motionCurveSlowEffects
    }
}

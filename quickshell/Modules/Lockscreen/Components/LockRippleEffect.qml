pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// GPU-accelerated lockscreen unlock ripple effect with fluid wave crest
// and microscopic sparkle dust
Item {
    id: root

    // --- Public API ---
    property real centerX: width / 2
    property real centerY: height / 2
    property real maxRadius: 0
    property real rippleProgress: 0.0
    property color rippleColor: Theming.surfaceOn

    // --- Signals & Triggers ---
    signal rippleFinished

    function startRipple(x, y) {
        root.centerX = (x !== undefined && x > 0) ? x : width / 2;
        root.centerY = (y !== undefined && y > 0) ? y : height / 2;
        const maxDist = Math.max(Math.hypot(root.centerX, root.centerY), Math.hypot(width - root.centerX, root.centerY), Math.hypot(root.centerX, height - root.centerY), Math.hypot(width - root.centerX, height - root.centerY));
        root.maxRadius = (maxDist > 0 ? maxDist : Math.hypot(width, height)) * 1.15;

        root.rippleProgress = 0.0;
        rippleAnim.restart();
        activeTimer.restart();
    }

    anchors.fill: parent
    z: 100
    clip: true
    visible: rippleAnim.running || activeTimer.running

    Timer {
        id: activeTimer

        interval: MatusMotion.scaledMs(1900)
        repeat: false
        onTriggered: root.rippleFinished()
    }

    SequentialAnimation {
        id: rippleAnim

        NumberAnimation {
            target: root
            property: "rippleProgress"
            from: 0.0
            to: 1.0
            duration: MatusMotion.scaledMs(1500)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveEmphasizedDecel
        }
    }

    ShaderEffect {
        id: rippleShader

        property real widthPx: root.width
        property real heightPx: root.height
        property real centerX: root.centerX
        property real centerY: root.centerY
        property real progress: root.rippleProgress
        property real maxRadius: root.maxRadius
        property color rippleColor: root.rippleColor

        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("../../../Shaders/qsb/lockripple.frag.qsb")
    }
}

// MaterialLoadingIndicator — circular loading indicator with a morphing M3
// shape inside. Cycles through 6 M3 Expressive shapes (SoftBurst -> Cookie9Sided
// -> Pill -> Sunny -> Cookie4Sided -> Oval). Pentagon is excluded — its
// centroid is off-center (AABB-centered != centroid-centered).
// The tokens here are purposely hard coded to match the M3 spec. The shapes are animated with a spring-based

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Shapes

Rectangle {
    id: root

    property bool loading: true
    property real implicitSize: 48
    property color containerColor: Theming.primaryContainer
    property color shapeColor: Theming.primary

    readonly property var _shapes: [MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Pill, MaterialShape.Shape.Sunny, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Oval]

    readonly property real _stiffness: 180
    readonly property real _dampingRatio: 0.99
    readonly property real _visibilityThreshold: 0.005
    readonly property real _leapRotationAmount: 60
    readonly property real _leapScaleAmount: 0.14
    readonly property int _morphInterval: 650

    readonly property real _springWn: Math.sqrt(_stiffness)
    readonly property real _springWd: _springWn * Math.sqrt(1 - _dampingRatio * _dampingRatio)
    readonly property real _springZa: _dampingRatio * _springWn
    readonly property real _springR: _springZa / _springWd
    readonly property real _springDuration: Math.log(_visibilityThreshold * Math.sqrt(1 - _dampingRatio * _dampingRatio)) / (-_springZa)
    readonly property real _springMaxVel: {
        const z = _dampingRatio;
        return _springWn * Math.exp(-z * Math.acos(z) / Math.sqrt(1 - z * z));
    }

    property int _shapeIndex: 0
    property real _continuousRotation: 0
    property real _bankedRotation: 0
    property real _thisLeapRotation: 0
    property real _leapScale: 1
    property bool _springSettled: true

    readonly property bool _effectiveVisible: root.visible && (root.Window.window ? root.Window.window.visible : false)

    implicitWidth: implicitSize
    implicitHeight: implicitSize
    radius: Math.min(width, height) / 2
    color: containerColor

    RotationAnimation on _continuousRotation {
        running: root.loading && root._effectiveVisible
        duration: 4666
        easing.type: Easing.Linear
        loops: Animation.Infinite
        from: 0
        to: 360
    }

    ElapsedTimer {
        id: _springClock
    }

    Timer {
        interval: root._morphInterval
        running: root.loading && root._effectiveVisible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root._bankedRotation = (root._bankedRotation + root._thisLeapRotation) % 360;
            root._thisLeapRotation = 0;
            root._shapeIndex = (root._shapeIndex + 1) % root._shapes.length;
            root._leapScale = 1;
            root._springSettled = false;
            _springClock.restart();
        }
    }

    FrameAnimation {
        running: root.loading && root._effectiveVisible && !root._springSettled
        onTriggered: {
            const t = _springClock.elapsed();
            if (t >= root._springDuration) {
                root._thisLeapRotation = root._leapRotationAmount;
                root._leapScale = 1;
                root._springSettled = true;
                return;
            }
            const decay = Math.exp(-root._springZa * t);
            const pos = 1 - decay * (Math.cos(root._springWd * t) + root._springR * Math.sin(root._springWd * t));
            const vel = decay * (root._springWn * root._springWn / root._springWd) * Math.sin(root._springWd * t);
            root._thisLeapRotation = pos * root._leapRotationAmount;
            root._leapScale = 1 + (vel / root._springMaxVel) * root._leapScaleAmount;
        }
    }

    MaterialShape {
        id: innerShape

        anchors.centerIn: parent
        shape: root._shapes[root._shapeIndex]
        color: root.shapeColor
        implicitSize: root.implicitSize * 0.7
        scale: root._leapScale
        rotation: root._continuousRotation + root._bankedRotation + root._thisLeapRotation
    }
}

import QtQuick
import qs.Core

QtObject {
    id: root

    property bool isOpen: false
    readonly property real _overshoot: Math.max(0, _spatialProgress - 1)
    readonly property real panelOpacity: isOpen ? 1.0 : Math.min(1, _opacityProgress)
    readonly property real panelScale: MatusConfig.animOvershootEnabled ? (0.92 + 0.08 * Math.min(1, _spatialProgress) + _overshoot * Theming.panelOvershootScale) : (0.94 + 0.06 * _spatialProgress)
    readonly property real panelOffsetY: MatusConfig.animOvershootEnabled ? (20 * Math.max(0, 1 - _spatialProgress) - _overshoot * Theming.panelOvershootOffset) : (12 * (1 - _spatialProgress))
    property real _opacityProgress: 0
    property real _spatialProgress: 0
    property bool _animating: false
    // Configurable properties for the open spatial animation
    property var spatialCurve: Theming.motionCurveDefaultSpatial
    property int spatialDuration: Theming.motionDurationDefaultSpatial
    // Explicit properties to bypass QML Behavior state evaluation quirks
    property var _curve: Theming.motionCurveDefaultSpatial
    property int _duration: Theming.motionDurationDefaultSpatial

    signal closeFinished()

    onIsOpenChanged: {
        _animating = true;
        _curve = isOpen ? spatialCurve : Theming.motionCurveDefaultEffects;
        _duration = isOpen ? spatialDuration : Theming.motionDurationDefaultEffects;
        _opacityProgress = isOpen ? 1 : 0;
        _spatialProgress = isOpen ? 1 : 0;
    }

    Behavior on _opacityProgress {
        NumberAnimation {
            duration: root._duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._curve
        }
    }

    Behavior on _spatialProgress {
        NumberAnimation {
            duration: root._duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._curve
            onRunningChanged: {
                if (!running && root._animating) {
                    root._animating = false;
                    if (!root.isOpen)
                        root.closeFinished();
                }
            }
        }
    }
}

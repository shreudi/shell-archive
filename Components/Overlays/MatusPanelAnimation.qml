import QtQuick
import qs.Core

QtObject {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property int openDuration: Theming.motionDurationDefaultSpatial
    property int closeDuration: Theming.motionDurationDefaultEffects
    property var openCurve: Theming.motionCurveDefaultEffects
    property var closeCurve: Theming.motionCurveDefaultEffects

    // --- Layout & Geometry Outputs ---
    readonly property real progress: _progress
    readonly property real scale: 0.94 + 0.06 * _progress
    readonly property real offsetY: 12 * (1 - _progress)
    readonly property real panelOpacity: isOpen ? 1 : Math.min(1, _progress)

    // --- Local State ---
    property real _progress: 0
    property bool animating: false

    signal closeFinished

    onIsOpenChanged: {
        animating = true;
        _progress = isOpen ? 1 : 0;
    }

    Behavior on _progress {
        NumberAnimation {
            duration: root.isOpen ? root.openDuration : root.closeDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.isOpen ? root.openCurve : root.closeCurve
            onRunningChanged: {
                if (!running && root.animating) {
                    root.animating = false;
                    if (!root.isOpen)
                        root.closeFinished();
                }
            }
        }
    }
}

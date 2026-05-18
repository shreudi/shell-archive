import QtQuick
import qs.Core

QtObject {
    id: root

    property bool isOpen: false
    readonly property real _overshoot: Math.max(0, _openProgress - 1)
    readonly property real panelOpacity: Math.min(1, _openProgress)
    readonly property real panelScale: MatusConfig.animOvershootEnabled ? (0.92 + 0.08 * Math.min(1, _openProgress) + _overshoot * Theming.panelOvershootScale) : (0.94 + 0.06 * _openProgress)
    readonly property real panelOffsetY: MatusConfig.animOvershootEnabled ? (20 * Math.max(0, 1 - _openProgress) - _overshoot * Theming.panelOvershootOffset) : (12 * (1 - _openProgress))
    property real _openProgress: 0
    property bool _animating: false
    property var _currentEasing: Theming.panelOpenEasing

    signal closeFinished()

    onIsOpenChanged: {
        _currentEasing = isOpen ? Theming.panelOpenEasing : Theming.panelCloseEasing;
        _animating = true;
        _openProgress = isOpen ? 1 : 0;
    }

    Behavior on _openProgress {
        NumberAnimation {
            duration: Theming.animDurationPanel
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._currentEasing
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

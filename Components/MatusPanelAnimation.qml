import QtQuick
import qs.Core

QtObject {
    id: root

    property bool isOpen: false
    readonly property real panelOpacity: _openProgress
    readonly property real panelScale: 0.94 + 0.06 * _openProgress
    readonly property real panelOffsetY: 12 * (1 - _openProgress)
    property real _openProgress: 0
    property bool _animating: false

    signal closeFinished()

    onIsOpenChanged: {
        _animating = true;
        _openProgress = isOpen ? 1 : 0;
    }

    Behavior on _openProgress {
        NumberAnimation {
            duration: Theming.animDurationMedium
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.isOpen ? Theming.animEasingEmphasizedDecel : Theming.animEasingEmphasizedAccel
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

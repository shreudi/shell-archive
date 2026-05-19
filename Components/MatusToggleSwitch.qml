import QtQuick
import qs.Core

Rectangle {
    id: root

    property bool checked: false
    property real _progress: 0
    readonly property real _overshootAmp: MatusConfig.animOvershootEnabled ? 5 * (MatusConfig.animOvershootStrength / 100) : 0
    readonly property real _travelRange: root.width - thumb.currentSize - 6
    readonly property real _minX: 3
    readonly property real _maxX: 3 + _travelRange
    readonly property real _overshootInset: MatusConfig.animOvershootEnabled ? 3 : 0
    readonly property real _amplifiedX: {
        var base = _minX + _travelRange * root._progress;
        var overshoot = root._progress - (root.checked ? 1 : 0);
        var x = base + overshoot * _travelRange * root._overshootAmp;
        return Math.max(_minX - _overshootInset, Math.min(_maxX + _overshootInset, x));
    }

    signal toggled()

    width: Theming.toggleWidth
    height: Theming.toggleHeight
    radius: height / 2
    clip: true
    onCheckedChanged: {
        _progress = checked ? 1 : 0;
    }
    color: root.checked ? Theming.primary : Theming.outlineVariant

    Rectangle {
        id: thumb

        readonly property real uncheckedSize: 16
        readonly property real checkedSize: 22
        readonly property real currentSize: uncheckedSize + (checkedSize - uncheckedSize) * Math.min(1, Math.max(0, root._progress))

        width: currentSize
        height: currentSize
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root._amplifiedX
        color: root.checked ? Theming.primaryOn : Theming.surfaceOn
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

    Behavior on _progress {
        NumberAnimation {
            duration: root.checked ? Theming.animDurationMedium : Theming.animDurationShort
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusConfig.animOvershootEnabled ? Theming.animEasingExpressiveDefaultSpatial : Theming.animEasingStandard
        }

    }

}

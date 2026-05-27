import QtQuick
import qs.Core

Rectangle {
    id: root

    property bool checked: false
    property real _progress: 0
    readonly property real _overshootAmp: MatusConfig.animOvershootEnabled ? 2 * (MatusConfig.animOvershootStrength / 100) : 0
    readonly property real _leftMargin: 8
    readonly property real _rightMargin: 4
    readonly property real _travelRange: root.width - thumb.currentSize - _leftMargin - _rightMargin
    readonly property real _minX: _leftMargin
    readonly property real _maxX: _leftMargin + _travelRange
    readonly property real _overshootInset: MatusConfig.animOvershootEnabled ? 2 : 0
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
    color: root.checked ? Theming.primary : Theming.withAlpha(Theming.outlineVariant, 0.5)
    border.width: root.checked ? 0 : Theming.toggleOutlineWidth
    border.color: Theming.withAlpha(Theming.outline, 0.5)

    Rectangle {
        id: thumb

        readonly property real uncheckedSize: 14
        readonly property real checkedSize: 24
        readonly property real currentSize: uncheckedSize + (checkedSize - uncheckedSize) * Math.min(1, Math.max(0, root._progress))
        readonly property string _icon: {
            if (root.checked && root._progress >= 0.9)
                return "check";

            if (root._progress > 0)
                return "check_indeterminate_small";

            return "";
        }
        readonly property real _iconOpacity: Math.min(1, Math.max(0, (root._progress - 0.3) / 0.7))

        width: currentSize
        height: currentSize
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root._amplifiedX
        color: root.checked ? Theming.primaryOn : Theming.withAlpha(Theming.surfaceOn, 0.5)

        Text {
            anchors.centerIn: parent
            text: parent._icon
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Math.round(parent.currentSize * 0.65)
            color: Theming.primary
            opacity: parent._iconOpacity
        }

    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

    Behavior on border.width {
        NumberAnimation {
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }

    }

    Behavior on _progress {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }

    }

}

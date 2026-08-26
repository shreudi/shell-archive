import QtQuick
import QtQuick.Shapes
import qs.Core

Item {
    id: root

    property real value: 0
    property bool indeterminate: false
    property bool revealActive: true
    property real size: Theming.progressSize
    property real thickness: Theming.progressThickness
    property color indicatorColor: Theming.primary
    property color trackColor: Theming.surfaceContainerHighest
    property color stopColor: indicatorColor
    property bool showStopIndicator: true
    readonly property real _radius: (size - thickness) / 2
    readonly property real _cx: size / 2
    readonly property real _cy: size / 2
    readonly property real _targetSweep: {
        if (indeterminate)
            return 270;

        if (!revealActive)
            return 0;

        return Math.max(0, Math.min(360, value * 360));
    }
    property real _sweepAngle: _targetSweep
    property alias contentItem: centerLoader.sourceComponent

    implicitWidth: size
    implicitHeight: size
    on_TargetSweepChanged: {
        if (!indeterminate)
            _sweepAngle = _targetSweep;
    }
    onIndeterminateChanged: {
        if (indeterminate)
            _sweepAngle = 270;
    }

    Shape {
        id: trackShape

        anchors.fill: parent
        asynchronous: true
        vendorExtensionsEnabled: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            id: trackPath

            strokeColor: root.trackColor
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root._cx
                centerY: root._cy
                radiusX: root._radius
                radiusY: root._radius
                startAngle: -90
                sweepAngle: 360
            }
        }

        ShapePath {
            id: activePath

            strokeColor: root._sweepAngle > 0 ? root.indicatorColor : "transparent"
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root._cx
                centerY: root._cy
                radiusX: root._radius
                radiusY: root._radius
                startAngle: -90
                sweepAngle: root._sweepAngle
            }
        }

        ShapePath {
            id: stopDot

            strokeColor: "transparent"
            strokeWidth: 0
            fillColor: root.showStopIndicator && root._sweepAngle > 0 && root._sweepAngle < 360 ? root.stopColor : "transparent"

            PathAngleArc {
                centerX: {
                    var angle = (-90 + root._sweepAngle) * Math.PI / 180;
                    return root._cx + root._radius * Math.cos(angle);
                }
                centerY: {
                    var angle = (-90 + root._sweepAngle) * Math.PI / 180;
                    return root._cy + root._radius * Math.sin(angle);
                }
                radiusX: root.thickness / 2
                radiusY: root.thickness / 2
                startAngle: 0
                sweepAngle: 360
            }
        }

        RotationAnimator on rotation {
            running: root.indeterminate
            from: 0
            to: 360
            duration: Theming.plainDurationExtraLong2
            loops: Animation.Infinite
        }
    }

    Loader {
        id: centerLoader

        anchors.centerIn: parent
        active: sourceComponent != null
    }

    Behavior on _sweepAngle {
        enabled: !indeterminate

        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }
}

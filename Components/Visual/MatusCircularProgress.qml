import QtQuick
import QtQuick.Shapes
import qs.Core

Item {
    id: root

    // --- Public API ---
    property real value: 0
    property bool indeterminate: false
    property bool revealActive: true
    property int revealDelay: 0
    property real size: Theming.progressSize
    property real thickness: Theming.progressThickness
    property color indicatorColor: Theming.primary
    property color trackColor: Theming.surfaceContainerHighest
    property color stopColor: indicatorColor
    property bool showStopIndicator: true
    property string iconName: ""
    property color iconColor: indicatorColor
    property real gapAngle: 360 / 36
    property real startAngle: -90

    // --- Geometry & Calculations ---
    readonly property real _radius: (size - thickness) / 2
    readonly property real _cx: size / 2
    readonly property real _cy: size / 2
    // Delayed reveal gate — true once revealActive has been held for revealDelay
    property bool revealed: revealDelay === 0 && revealActive
    readonly property real _targetSweep: {
        if (indeterminate)
            return 120;

        if (!revealed)
            return 0;

        return Math.max(0, Math.min(360, value * 360));
    }
    property real _sweepAngle: _targetSweep
    property alias contentItem: centerLoader.sourceComponent

    function startReveal() {
        if (revealDelay > 0)
            revealTimer.restart();
        else
            revealed = true;
    }

    implicitWidth: size
    implicitHeight: size
    on_TargetSweepChanged: {
        if (!indeterminate)
            _sweepAngle = _targetSweep;
    }
    onIndeterminateChanged: {
        if (indeterminate)
            _sweepAngle = 120;
    }
    onRevealActiveChanged: {
        if (revealActive)
            startReveal();
        else {
            revealTimer.stop();
            revealed = false;
        }
    }

    // Construction while already open (delayed hosts) — the changed handler
    // above never fires, so kick the reveal from here instead
    Component.onCompleted: {
        if (revealDelay > 0 && revealActive)
            startReveal();
    }

    Shape {
        id: progressShape

        anchors.fill: parent
        asynchronous: true
        vendorExtensionsEnabled: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            id: activePath

            strokeColor: root._sweepAngle > (root.gapAngle * 2) ? root.indicatorColor : "transparent"
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root._cx
                centerY: root._cy
                radiusX: root._radius
                radiusY: root._radius
                startAngle: root.startAngle + root.gapAngle
                sweepAngle: Math.max(0, root._sweepAngle - root.gapAngle * 2)
            }
        }

        ShapePath {
            id: trackPath

            strokeColor: (!root.indeterminate && (360 - root._sweepAngle) > (root.gapAngle * 2)) ? root.trackColor : "transparent"
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root._cx
                centerY: root._cy
                radiusX: root._radius
                radiusY: root._radius
                startAngle: root.startAngle + root._sweepAngle + root.gapAngle
                sweepAngle: Math.max(0, 360 - root._sweepAngle - root.gapAngle * 2)
            }
        }

        ShapePath {
            id: stopDot

            strokeColor: "transparent"
            strokeWidth: 0
            fillColor: root.showStopIndicator && !root.indeterminate && root._sweepAngle > 0 && root._sweepAngle < 360 ? root.stopColor : "transparent"

            PathAngleArc {
                centerX: {
                    // Align perfectly with the very end of the empty track path
                    var angle = (root.startAngle - root.gapAngle) * Math.PI / 180;
                    return root._cx + root._radius * Math.cos(angle);
                }
                centerY: {
                    var angle = (root.startAngle - root.gapAngle) * Math.PI / 180;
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

    MatusIcon {
        id: innerIcon

        visible: root.iconName !== "" && centerLoader.sourceComponent == null
        text: root.iconName
        fill: 1
        color: root.iconColor
        font.pixelSize: Math.round(root.size * 0.38)
        anchors.fill: parent
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    Loader {
        id: centerLoader

        anchors.centerIn: parent
        active: sourceComponent != null
    }

    Behavior on _sweepAngle {
        enabled: !indeterminate

        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Timer {
        id: revealTimer

        interval: Theming.scaledMs(root.revealDelay)
        onTriggered: root.revealed = true
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.Core

Item {
    id: root

    property real value: 0
    property real lineWidth: 2 * Theming.paddingMultiplier
    property real wavelength: 20 * Theming.paddingMultiplier
    property real amplitude: 1.6 * Theming.paddingMultiplier
    property bool isPlaying: false
    property color trackColor: Theming.withAlpha(Theming.surfaceVariant, Theming.opacityHint)
    property color fillColor: Theming.primary
    property color playheadColor: Theming.primary
    property bool seekEnabled: true
    property real from: 0
    property real to: 100
    property real currentAmp: isPlaying ? amplitude : 0
    property real phase: 0.0
    property real dpr: root.window ? root.window.devicePixelRatio : 1

    property bool _dragging: false
    property real _dragValue: 0
    readonly property real _rawVisualValue: (value - from) / Math.max(1e-6, to - from)
    readonly property bool _windowVisible: root.Window.window ? root.Window.window.visible : false
    property real _animPosition: _windowVisible ? _rawVisualValue : 0.0
    readonly property real _effectiveValue: _dragging ? (_dragValue - from) / Math.max(1e-6, to - from) : _animPosition
    readonly property real k: (2 * Math.PI) / Math.max(1e-6, wavelength)

    readonly property real waveOffsetX: {
        var r = phase / k
        var m = wavelength
        r = r % m
        return r < 0 ? -(r + m) : -r
    }

    signal seekRequested(real position)

    function snap(v) {
        return Math.round(v * dpr) / dpr
    }

    function waveY(x) {
        return root.height / 2 + root.currentAmp * Math.sin((x / root.wavelength) * 2 * Math.PI + root.phase)
    }

    function buildStaticWave() {
        var start = snap(root.lineWidth / 2) - 2 * root.wavelength
        var end = width + 2 * root.wavelength
        if (end <= start) {
            waveSvg.path = ""
            return
        }

        var halfPeriod = root.wavelength / 2
        var midY = root.height / 2
        var x0 = start
        var d = "M " + x0 + " " + (midY + root.currentAmp * Math.sin(root.k * x0))

        while (x0 < end) {
            var x1 = Math.min(x0 + halfPeriod, end)
            var dx = x1 - x0
            var yA = midY + root.currentAmp * Math.sin(root.k * x0)
            var yB = midY + root.currentAmp * Math.sin(root.k * x1)
            var dyA = root.currentAmp * Math.cos(root.k * x0) * root.k
            var dyB = root.currentAmp * Math.cos(root.k * x1) * root.k
            var c1x = x0 + dx / 3
            var c1y = yA + (dyA * dx) / 3
            var c2x = x1 - dx / 3
            var c2y = yB - (dyB * dx) / 3
            d += " C " + c1x + " " + c1y + " " + c2x + " " + c2y + " " + x1 + " " + yB
            x0 = x1
        }
        waveSvg.path = d
    }

    implicitHeight: Math.max(amplitude * 2 + lineWidth, 16 * Theming.paddingMultiplier)

    onIsPlayingChanged: currentAmp = isPlaying ? amplitude : 0

    onWidthChanged: Qt.callLater(buildStaticWave)

    onHeightChanged: Qt.callLater(buildStaticWave)

    onCurrentAmpChanged: Qt.callLater(buildStaticWave)

    onWavelengthChanged: Qt.callLater(buildStaticWave)

    Component.onCompleted: {
        currentAmp = isPlaying ? amplitude : 0
        buildStaticWave()
    }

    Behavior on currentAmp {
        NumberAnimation {
            duration: Theming.plainDurationMedium1
            easing.type: Easing.OutCubic
        }
    }

    Behavior on _animPosition {
        enabled: !root._dragging

        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    Shape {
        id: flatTrack

        anchors.fill: parent
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.trackColor
            strokeWidth: snap(root.lineWidth)
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"

            PathMove {
                x: Math.min(root.width, snap(root.width * root._effectiveValue + playhead.width / 2))
                y: snap(root.height / 2)
            }

            PathLine {
                x: root.width
                y: snap(root.height / 2)
            }
        }
    }

    Item {
        id: waveClip

        readonly property real startX: snap(root.lineWidth / 2)
        readonly property real endX: Math.max(startX, Math.min(snap(root.width * root._effectiveValue - root.lineWidth / 2), width))

        anchors.fill: parent
        clip: true

        Rectangle {
            id: waveMask

            anchors.top: parent.top
            anchors.bottom: parent.bottom
            x: 0
            width: waveClip.endX
            color: "transparent"
            clip: true

            Shape {
                id: waveShape

                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width + 4 * root.wavelength
                antialiasing: true
                preferredRendererType: Shape.CurveRenderer
                x: waveOffsetX

                ShapePath {
                    strokeColor: root.fillColor
                    strokeWidth: snap(root.lineWidth)
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"

                    PathSvg {
                        id: waveSvg

                        path: ""
                    }
                }
            }
        }

        Rectangle {
            width: snap(root.lineWidth)
            height: snap(root.lineWidth)
            radius: width / 2
            color: root.fillColor
            x: waveClip.startX - width / 2
            y: waveY(waveClip.startX) - height / 2
            visible: waveClip.endX > waveClip.startX
            z: 2
        }

        Rectangle {
            width: snap(root.lineWidth)
            height: snap(root.lineWidth)
            radius: width / 2
            color: root.fillColor
            x: waveClip.endX - width / 2
            y: waveY(waveClip.endX) - height / 2
            visible: waveClip.endX > waveClip.startX
            z: 2
        }
    }

    Rectangle {
        id: playhead

        width: 3.5 * Theming.paddingMultiplier
        height: Math.max(root.lineWidth + 12 * Theming.paddingMultiplier, 16 * Theming.paddingMultiplier)
        radius: width / 2
        color: root.playheadColor
        x: snap(root.width * root._effectiveValue) - width / 2
        y: snap(root.height / 2) - height / 2
        z: 3
    }

    FrameAnimation {
        running: root.visible && (root.isPlaying || root.currentAmp > 0)
        onTriggered: {
            if (root.isPlaying)
                root.phase += 0.03 * frameTime * 60
        }
    }

    MouseArea {
        function _updateDragValue(x) {
            var ratio = Math.max(0, Math.min(1, x / root.width))
            _dragValue = root.from + ratio * (root.to - root.from)
        }

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.seekEnabled
        preventStealing: true

        onPressed: function(mouse) {
            _dragging = true
            _updateDragValue(mouse.x)
        }

        onPositionChanged: function(mouse) {
            if (_dragging)
                _updateDragValue(mouse.x)
        }

        onReleased: function(mouse) {
            if (_dragging) {
                _updateDragValue(mouse.x)
                root.seekRequested(_dragValue)
                _dragging = false
            }
        }

        onCanceled: _dragging = false
    }
}

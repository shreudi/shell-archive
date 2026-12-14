pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations

// Thin squiggle seek slider shared by the media widget variants: wavy played
// portion, straight remaining track, round thumb at the junction.
Item {
    id: root

    property real position: 0
    property real duration: 0
    property bool canSeek: false
    property bool isPlaying: false
    property color waveColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
    property color trackColor: Theming.withAlpha(Theming.surfaceOn, 0.95)
    property color thumbColor: Theming.withAlpha(Theming.surfaceOn, 0.7)
    property real lineWidth: 2.5
    property real waveAmplitude: 3.25
    property real waveLength: 20
    property real thumbSize: 13
    // Canvas backing-store scale (widget renderScale) so the stroke stays
    // crisp when the widget canvas is scaled up.
    property real pixelScale: 1

    property bool _dragging: false
    property real _dragRatio: 0
    property real _phase: 0
    // Flatten-on-pause, mirroring MatusWaveSlider: amplitude eases to 0
    // when playback stops so the played portion settles into the track.
    property real _amp: root.isPlaying ? root.waveAmplitude : 0

    readonly property real _ratio: root._dragging ? root._dragRatio : (root.duration > 0 ? Math.max(0, Math.min(1, root.position / root.duration)) : 0)
    readonly property real _thumbX: Math.max(root.thumbSize / 2, Math.min(root.width - root.thumbSize / 2, root._ratio * root.width))
    readonly property real _midY: root.height / 2

    signal seekRequested(real position)

    implicitWidth: 100
    implicitHeight: 18

    on_RatioChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    onWaveColorChanged: canvas.requestPaint()
    onTrackColorChanged: canvas.requestPaint()
    onThumbColorChanged: canvas.requestPaint()
    onPixelScaleChanged: canvas.requestPaint()
    on_PhaseChanged: canvas.requestPaint()
    on_AmpChanged: canvas.requestPaint()
    Component.onCompleted: canvas.requestPaint()

    Behavior on _amp {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    // Traveling wave while playing, same 2s loop as MatusWaveSlider.
    NumberAnimation on _phase {
        running: root.isPlaying && root.visible
        from: 0
        to: 6.2832
        duration: 2000
        easing.type: Easing.Linear
        loops: Animation.Infinite
    }

    // Squiggle + straight track + thumb. Repainted on ratio/size/color
    // changes and per-frame from the phase loop while playing (tiny canvas).
    Canvas {
        id: canvas

        width: Math.max(1, Math.round(root.width * root.pixelScale))
        height: Math.max(1, Math.round(root.height * root.pixelScale))
        antialiasing: true
        transformOrigin: Item.TopLeft
        scale: 1 / Math.max(1, root.pixelScale)

        onPaint: {
            const ctx = getContext("2d")
            ctx.setTransform(1, 0, 0, 1, 0, 0)
            ctx.clearRect(0, 0, width, height)
            ctx.scale(root.pixelScale, root.pixelScale)

            const mid = root._midY
            const thumbX = root._thumbX
            const k = 2 * Math.PI / Math.max(1, root.waveLength)

            // Played squiggle
            ctx.strokeStyle = root.waveColor
            ctx.lineWidth = root.lineWidth
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.beginPath()
            ctx.moveTo(0, mid)
            for (var x = 0; x <= thumbX; x += 2)
                ctx.lineTo(x, mid + root._amp * Math.sin(k * x - root._phase))
            ctx.lineTo(thumbX, mid + root._amp * Math.sin(k * thumbX - root._phase))
            ctx.stroke()

            // Remaining straight track
            ctx.strokeStyle = root.trackColor
            ctx.beginPath()
            ctx.moveTo(thumbX, mid)
            ctx.lineTo(root.width, mid)
            ctx.stroke()

            // Thumb
            ctx.fillStyle = root.thumbColor
            ctx.beginPath()
            ctx.arc(thumbX, mid, root.thumbSize / 2, 0, Math.PI * 2)
            ctx.fill()
        }
    }

    MouseArea {
        id: seekArea

        function ratioAt(mouseX) {
            return Math.max(0, Math.min(1, mouseX / Math.max(1, root.width)))
        }

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        enabled: root.canSeek && root.duration > 0
        cursorShape: enabled ? (pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor) : Qt.ArrowCursor

        onPressed: mouse => {
            root._dragging = true
            root._dragRatio = ratioAt(mouse.x)
        }

        onPositionChanged: mouse => {
            if (root._dragging)
                root._dragRatio = ratioAt(mouse.x)
        }

        onReleased: mouse => {
            if (root._dragging) {
                root.seekRequested(ratioAt(mouse.x) * root.duration)
                root._dragging = false
            }
        }

        onCanceled: root._dragging = false
    }
}

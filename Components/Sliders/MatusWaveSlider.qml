pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Material 3 Expressive Wave Slider (Figma Spec Geometry)
// Features: 16px thick track, 4x44 pill handle, 6px track gaps,
// asymmetric track radii (8px outer, 2px inner), flatten-on-pause.
// Rendering: Canvas with bezier wave + native round lineCap on both ends.
Item {
    id: root

    // --- Public API ---
    property real value: 0
    property real from: 0
    property real to: 100
    property bool isPlaying: false
    property bool seekEnabled: true

    // --- Wave Math ---
    property int frequency: 7
    property real amplitudeMultiplier: 0.35

    // --- Colors ---
    property color trackColor: Theming.withAlpha(Theming.secondaryContainer, MatusConfig.layerTransparency + 0.2) // slightly more opaque
    property color fillColor: Theming.primary
    property color playheadColor: Theming.primary
    property color stopColor: Theming.primary

    // --- Geometry ---
    // Track: 16px height, Handle: 4x44px, Gaps: 6px
    property real lineWidth: 16 * Theming.paddingMultiplier

    readonly property real _handleWidth: 4 * Theming.paddingMultiplier
    readonly property real _handleBaseHeight: 44 * Theming.paddingMultiplier
    readonly property real _handleHoverHeight: 48 * Theming.paddingMultiplier
    readonly property real _handlePressHeight: 52 * Theming.paddingMultiplier

    readonly property real _handleGap: 6 * Theming.spacingMultiplier

    readonly property real _trackHeight: 16 * Theming.paddingMultiplier
    readonly property real _trackOuterRadius: 8 * Theming.paddingMultiplier
    readonly property real _trackInnerRadius: 2 * Theming.paddingMultiplier

    // --- Internal state ---
    property bool _dragging: false
    property real _dragPos: 0
    property real _waveProgress: 0
    property real dpr: root.window ? root.window.devicePixelRatio : 1

    readonly property real amplitude: lineWidth * amplitudeMultiplier

    // M3 FLATTEN-ON-PAUSE: Animate amplitude to 0 when playback stops
    property real currentAmp: isPlaying ? amplitude : 0

    // Active track thinness — wave stroke + caps render thinner than the remaining
    // track while waving, matching it when paused. 0.6 = 60% of lineWidth.
    property real activeLineWidth: isPlaying ? lineWidth * 0.6 : lineWidth

    // --- Derived math ---
    readonly property real _range: to - from
    readonly property real _normalizedValue: (value - from) / Math.max(1e-6, _range)
    property real _pos: _dragging ? _dragPos : Math.max(0, Math.min(1, _normalizedValue))
    readonly property real _phase: _waveProgress * 2 * Math.PI

    readonly property real _effectiveWidth: Math.max(1e-6, root.width - root._handleWidth - root._handleGap * 2)
    readonly property real _filledWidth: Math.max(0, Math.min(root._effectiveWidth, root._pos * root._effectiveWidth))
    readonly property real _handleX: root._filledWidth + root._handleGap

    readonly property real wavelength: Math.max(1e-6, root._effectiveWidth / Math.max(1, root.frequency))
    readonly property real _k: (2 * Math.PI) / Math.max(1e-6, wavelength)

    readonly property bool _windowVisible: root.Window.window ? root.Window.window.visible : false

    signal seekRequested(real position)

    function snap(v) {
        return Math.round(v * dpr) / dpr;
    }

    implicitHeight: Math.max(amplitude * 2 + lineWidth, _handleBaseHeight)

    // Repaint the wave canvas whenever any painted root property changes
    on_WaveProgressChanged: waveCanvas.requestPaint()
    on_FilledWidthChanged: waveCanvas.requestPaint()
    onCurrentAmpChanged: waveCanvas.requestPaint()
    onActiveLineWidthChanged: waveCanvas.requestPaint()
    onFillColorChanged: waveCanvas.requestPaint()

    Behavior on currentAmp {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.OutCubic
        }
    }

    Behavior on activeLineWidth {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.OutCubic
        }
    }

    Behavior on _pos {
        enabled: !root._dragging

        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    // --- Inactive Track (Right of handle) ---
    Rectangle {
        id: remaining

        x: root._handleX + root._handleWidth + root._handleGap
        width: Math.max(0, root.width - x)
        height: root._trackHeight

        // Asymmetric Radii: 2px inner left, 8px outer right
        radius: root._trackOuterRadius
        topLeftRadius: root._trackInnerRadius
        bottomLeftRadius: root._trackInnerRadius
        topRightRadius: root._trackOuterRadius
        bottomRightRadius: root._trackOuterRadius

        color: root.trackColor
        visible: width > 0
        anchors.verticalCenter: parent.verticalCenter

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationDefaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveDefaultEffects
            }
        }

        // Static Track Stop Dot
        Rectangle {
            width: 4 * Theming.paddingMultiplier
            height: 4 * Theming.paddingMultiplier
            radius: width / 2
            color: root.stopColor
            anchors.right: parent.right
            anchors.rightMargin: 6 * Theming.paddingMultiplier
            anchors.verticalCenter: parent.verticalCenter
            visible: parent.width > 12 * Theming.paddingMultiplier
        }
    }

    // --- Active Wave Track ---
    // Canvas: bezier wave stroke with native round lineCap — no separate cap elements.
    // endX pulled back by w/2 so the round cap tip lands exactly at _filledWidth,
    // giving the same gap to the handle as the inactive track has on its left side.
    Canvas {
        id: waveCanvas

        anchors.fill: parent
        // Render at physical pixel resolution for HiDPI crispness (matches snap() convention)
        canvasSize: Qt.size(Math.max(1, width * root.dpr), Math.max(1, height * root.dpr))
        z: 1

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Component.onCompleted: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.scale(root.dpr, root.dpr);

            const w = snap(root.activeLineWidth);
            const midY = root.height / 2;
            const k = root._k;
            const amp = root.currentAmp;
            const ph = root._phase;

            // capX: stroke start. When fill is zero show the dot at the left edge.
            // Once fill grows past _trackOuterRadius the left cap pins there.
            const capX = root._filledWidth <= 0 ? 0 : Math.min(root._trackOuterRadius, root._filledWidth);
            // Pull endX back by w/2 so the round cap tip lands at _filledWidth,
            // matching the inactive track gap. Clamps to capX so tiny fills show as a dot.
            const endX = Math.max(capX, root._filledWidth - w / 2);
            const startY = midY + amp * Math.sin(k * capX + ph);

            ctx.strokeStyle = root.fillColor;
            ctx.lineWidth = w;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";

            ctx.beginPath();
            ctx.moveTo(capX, startY);

            if (endX <= capX) {
                // Zero-length stroke: lineCap=round renders a filled circle (the cap dot).
                ctx.lineTo(capX, startY);
            } else {
                // Half-period cubic bezier segments — derivative-matched for perfect sine
                // smoothness, identical quality to the original Shape/CurveRenderer path.
                const halfPeriod = root.wavelength / 2;
                let x0 = capX;
                while (x0 < endX) {
                    const x1 = Math.min(x0 + halfPeriod, endX);
                    const dx = x1 - x0;
                    const yA = midY + amp * Math.sin(k * x0 + ph);
                    const yB = midY + amp * Math.sin(k * x1 + ph);
                    const dyA = amp * Math.cos(k * x0 + ph) * k;
                    const dyB = amp * Math.cos(k * x1 + ph) * k;
                    ctx.bezierCurveTo(x0 + dx / 3, yA + (dyA * dx) / 3, x1 - dx / 3, yB - (dyB * dx) / 3, x1, yB);
                    x0 = x1;
                }
            }
            ctx.stroke();
        }
    }

    // --- Handle ---
    Rectangle {
        id: handle

        width: root._handleWidth
        height: {
            if (mouseArea.pressed)
                return root._handlePressHeight;
            if (mouseArea.containsMouse)
                return root._handleHoverHeight;
            return root._handleBaseHeight;
        }
        radius: 2 * Theming.paddingMultiplier // Base 2px rx
        color: root.playheadColor
        x: root._handleX
        z: 3
        anchors.verticalCenter: parent.verticalCenter

        Behavior on height {
            NumberAnimation {
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.OutBack
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationDefaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveDefaultEffects
            }
        }
    }

    // --- Phase animation ---
    NumberAnimation on _waveProgress {
        running: root._windowVisible && root.isPlaying
        from: 0
        to: 1
        duration: 2000
        easing.type: Easing.Linear
        loops: Animation.Infinite
    }

    // --- Interaction ---
    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.seekEnabled
        preventStealing: true
        cursorShape: root.seekEnabled ? (pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor) : Qt.ArrowCursor

        onPressed: function (mouse) {
            root._dragging = true;
            root._dragPos = Math.max(0, Math.min(1, mouse.x / root.width));
        }

        onPositionChanged: function (mouse) {
            if (root._dragging)
                root._dragPos = Math.max(0, Math.min(1, mouse.x / root.width));
        }

        onReleased: function (mouse) {
            if (root._dragging) {
                root._dragPos = Math.max(0, Math.min(1, mouse.x / root.width));
                root.seekRequested(root.from + root._dragPos * root._range);
                root._dragging = false;
            }
        }

        onCanceled: root._dragging = false
    }
}

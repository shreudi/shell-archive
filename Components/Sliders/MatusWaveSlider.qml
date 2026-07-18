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
    property color trackColor: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency + 0.1) // slightly more opaque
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

    // --- Reveal animation ---
    // On every window show, animate _pos from 0 to its current value with the
    // bouncy M3 spatial curve. Skipped when isPlaying on show — compounding
    // the reveal with the per-frame wave repaint is visually unstable.
    property real _revealFactor: 0
    property bool _revealComplete: false

    readonly property real amplitude: lineWidth * amplitudeMultiplier

    // M3 FLATTEN-ON-PAUSE: Animate amplitude to 0 when playback stops
    property real currentAmp: isPlaying ? amplitude : 0

    // Active track thinness — wave stroke + caps render thinner than the remaining
    // track while waving, matching it when paused. 0.6 = 60% of lineWidth.
    property real activeLineWidth: isPlaying ? lineWidth * 0.6 : lineWidth

    // --- Derived math ---
    readonly property real _range: to - from
    readonly property real _normalizedValue: (value - from) / Math.max(1e-6, _range)
    property real _pos: _dragging ? _dragPos : Math.max(0, Math.min(1, _normalizedValue * _revealFactor))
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

    on_WindowVisibleChanged: {
        if (!root._windowVisible) {
            // Hidden — reset state so the next open re-reveals.
            if (_revealAnimation.running)
                _revealAnimation.stop();
            root._revealComplete = false;
            root._revealFactor = 0;
            return;
        }
        if (root.isPlaying) {
            // Already waving — skip the reveal, jump straight to current.
            root._revealFactor = 1;
            root._revealComplete = true;
        } else {
            // Paused — play the bouncy reveal.
            root._revealFactor = 0;
            _revealAnimation.start();
        }
    }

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
        // Disabled during the reveal so _pos tracks _revealFactor instantly
        // (the reveal NumberAnimation drives the motion). Re-enabled once the
        // reveal settles for smooth value-tracking during playback.
        enabled: !root._dragging && root._revealComplete

        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    // Drives _revealFactor 0 → 1 on every window show (when paused). NumberAnimation
    // (not a Behavior) so we get onRunningChanged to flip _revealComplete exactly
    // when the reveal settles — re-enabling the _pos Behavior above.
    NumberAnimation {
        id: _revealAnimation

        target: root
        property: "_revealFactor"
        from: 0
        to: 1
        duration: Theming.motionDurationDefaultSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.motionCurveDefaultSpatial

        onRunningChanged: if (!running)
            root._revealComplete = true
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
    // Canvas: bezier wave band (butt-capped) + manual caps. The left cap is a full
    // disk (angle-independent round cap). The right cap is a half-rounded-rect whose
    // radius morphs w/2 (round, playing) → inner radius (corner, paused), rotated to
    // the wave tangent so it stays seamless during the flatten-on-pause.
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

            // Trailing cap morph (single interpolated shape — no overlay, no crossfade).
            // tcR goes round (w/2) while playing → inner radius when flat. flatness tracks
            // currentAmp so the cap radius morphs in lockstep with the flatten animation.
            const flatness = 1 - Math.min(1, Math.max(0, amp / Math.max(1e-6, root.amplitude)));
            const tcR = root._trackInnerRadius + (w / 2 - root._trackInnerRadius) * (1 - flatness);

            // endX recedes by tcR so the cap tip always lands at _filledWidth (same handle
            // gap as the inactive track) regardless of the current cap radius.
            const endX = Math.max(capX, root._filledWidth - tcR);

            const waveY = x => midY + amp * Math.sin(k * x + ph);
            const slope = x => amp * Math.cos(k * x + ph) * k;

            ctx.strokeStyle = root.fillColor;
            ctx.fillStyle = root.fillColor;
            ctx.lineWidth = w;
            ctx.lineCap = "butt"; // both ends owned manually so the trailing cap can morph
            ctx.lineJoin = "round";

            // Band (butt-capped).
            ctx.beginPath();
            ctx.moveTo(capX, waveY(capX));
            if (endX > capX) {
                // Half-period cubic bezier segments — derivative-matched for perfect sine
                // smoothness, identical quality to the original Shape/CurveRenderer path.
                const halfPeriod = root.wavelength / 2;
                let x0 = capX;
                while (x0 < endX) {
                    const x1 = Math.min(x0 + halfPeriod, endX);
                    const dx = x1 - x0;
                    const dyA = slope(x0);
                    const dyB = slope(x1);
                    ctx.bezierCurveTo(x0 + dx / 3, waveY(x0) + dyA * dx / 3, x1 - dx / 3, waveY(x1) - dyB * dx / 3, x1, waveY(x1));
                    x0 = x1;
                }
            }
            ctx.stroke();

            // Left cap: full disk = a round cap (a circle is angle-independent, so it
            // matches the old round lineCap at any wave slope). Only paint once the
            // band itself is being stroked (endX > capX), so no stray dot appears at
            // the left edge when the handle is pinned at zero.
            if (root._filledWidth > 0 && endX > capX) {
                ctx.beginPath();
                ctx.arc(capX, waveY(capX), w / 2, 0, Math.PI * 2);
                ctx.fill();
            }

            // Right (trailing) cap: a half-rounded-rect of radius tcR, rotated to the
            // wave tangent at endX so it stays glued to the wave during the flatten.
            // tcR = w/2 => semicircle (identical to a round cap); tcR = innerRadius =>
            // the paused corner mirroring the inactive track's handle-facing radius.
            if (root._filledWidth > 0 && endX > capX) {
                ctx.save();
                ctx.translate(endX, waveY(endX));
                ctx.rotate(Math.atan(slope(endX)));
                const w2 = w / 2;
                // Left edge overlaps into the band by `ov` so the cap's AA edge pixels
                // land over opaque stroke (same color) — kills the butt/cap hairline.
                const ov = 1.5;
                ctx.beginPath();
                ctx.moveTo(-ov, -w2);
                ctx.lineTo(0, -w2);
                ctx.quadraticCurveTo(tcR, -w2, tcR, -w2 + tcR);
                ctx.lineTo(tcR, w2 - tcR);
                ctx.quadraticCurveTo(tcR, w2, 0, w2);
                ctx.lineTo(-ov, w2);
                ctx.closePath();
                ctx.fill();
                ctx.restore();
            }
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

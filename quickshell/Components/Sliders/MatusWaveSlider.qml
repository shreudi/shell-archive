pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations

// Material 3 Expressive Wave Slider (Figma Spec Geometry)
// Features: 16px thick track, 4x44 pill handle, 6px track gaps,
// asymmetric track radii (8px outer, 2px inner), flatten-on-pause.
// Rendering: GPU fragment shader (Shaders/waveslider.frag), single draw call.
Item {
    id: root

    // --- Public API ---
    property real value: 0
    property real from: 0
    property real to: 100
    property bool isPlaying: false
    property bool seekEnabled: true
    property bool revealActive: true
    property bool soundEnabled: true

    // --- Wave Math ---
    property int frequency: 7
    property real amplitudeMultiplier: 0.35

    // --- Colors ---
    property color trackColor: Theming.withAlpha(Theming.secondaryContainer, MatusConfig.appearance.layerTransparency)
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

    readonly property real _capX: root._filledWidth <= 0 ? 0 : Math.min(root._trackOuterRadius, root._filledWidth)
    readonly property real _flatness: 1 - Math.min(1, Math.max(0, root.currentAmp / Math.max(1e-6, root.amplitude)))
    readonly property real _tcR: root._trackInnerRadius + (root.activeLineWidth / 2 - root._trackInnerRadius) * (1 - root._flatness)
    readonly property real _endX: Math.max(root._capX, root._filledWidth - root._tcR)

    signal seekRequested(real position)

    // --- Functions ---
    // Reveal path for a freshly-shown slider. Warm loaders can construct the
    // slider while the panel is already open, so onRevealActiveChanged alone
    // never fires; Component.onCompleted runs the same path (change handlers
    // miss the initial state).
    function startReveal() {
        if (root.isPlaying) {
            // Already waving — skip the reveal, jump straight to current.
            root._revealFactor = 1
            root._revealComplete = true
        } else {
            // Paused — play the bouncy reveal.
            root._revealFactor = 0
            _revealAnimation.start()
        }
    }

    onRevealActiveChanged: {
        if (!root.revealActive) {
            // Hidden — reset state so the next open re-reveals.
            if (_revealAnimation.running)
                _revealAnimation.stop()
            root._revealComplete = false
            root._revealFactor = 0
            return
        }
        startReveal()
    }

    Component.onCompleted: {
        if (revealActive)
            startReveal()
    }

    implicitHeight: Math.max(amplitude * 2 + lineWidth, _handleBaseHeight)

    Behavior on currentAmp {
        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.OutCubic
        }
    }

    Behavior on activeLineWidth {
        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.OutCubic
        }
    }

    Behavior on _pos {
        // Disabled during the reveal so _pos tracks _revealFactor instantly
        // (the reveal NumberAnimation drives the motion). Re-enabled once the
        // reveal settles for smooth value-tracking during playback.
        enabled: !root._dragging && root._revealComplete

        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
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
        duration: MatusMotion.durationDefaultSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveDefaultSpatial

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
            MatusColorAnim {
                type: MatusAnim.DefaultEffects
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
            visible: parent.width > 12 * Theming.paddingMultiplier && root.seekEnabled
        }
    }

    // --- Active Wave Track ---
    // Procedural GPU fragment shader (sine SDF + analytical anti-aliasing)
    // replacing 60 FPS CPU 2D Canvas software rasterization.
    ShaderEffect {
        id: waveShader

        property real itemWidth: width
        property real itemHeight: height
        property real capX: root._capX
        property real endX: root._endX
        property real filledWidth: root._filledWidth
        property real lineWidth: root.activeLineWidth
        property real amplitude: root.currentAmp
        property real k: root._k
        property real phase: root._phase
        property real tcR: root._tcR
        property color fillColor: root.fillColor

        anchors.fill: parent
        z: 1
        blending: true
        fragmentShader: Qt.resolvedUrl("../../Shaders/qsb/waveslider.frag.qsb")
    }

    // --- Handle ---
    Rectangle {
        id: handle

        visible: root.seekEnabled
        width: root._handleWidth
        height: {
            if (mouseArea.pressed)
                return root._handlePressHeight
            if (mouseArea.containsMouse)
                return root._handleHoverHeight
            return root._handleBaseHeight
        }
        radius: 2 * Theming.paddingMultiplier // Base 2px rx
        color: root.playheadColor
        x: root._handleX
        z: 3
        anchors.verticalCenter: parent.verticalCenter

        Behavior on height {
            NumberAnimation {
                duration: MatusMotion.durationFastSpatial
                easing.type: Easing.OutBack
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: MatusMotion.durationDefaultEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultEffects
            }
        }
    }

    // --- Phase animation ---
    NumberAnimation on _waveProgress {
        running: root.revealActive && root.isPlaying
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
            root._dragging = true
            root._dragPos = Math.max(0, Math.min(1, mouse.x / root.width))
        }

        onPositionChanged: function (mouse) {
            if (root._dragging)
                root._dragPos = Math.max(0, Math.min(1, mouse.x / root.width))
        }

        onReleased: function (mouse) {
            if (root._dragging) {
                root._dragPos = Math.max(0, Math.min(1, mouse.x / root.width))
                if (root.soundEnabled)
                    MatusSoundService.playUi("ui-tick")
                root.seekRequested(root.from + root._dragPos * root._range)
                root._dragging = false
            }
        }

        onCanceled: root._dragging = false
    }
}

// PlayPauseButton — dedicated play/pause button for the MediaPlayer control bar.
// Morphs between Cookie6Sided (paused, size 65) and SoftBurst (playing, size 100)
// using a single unified underdamped spring physics model.
// ponytail: PlayPauseButton uses an analytical spring solver for smooth morph and rotation.

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

Item {
    id: root

    // --- Properties -----------------------------------------------------------

    property bool isPlaying: false
    property bool clickable: true
    property real paddingMultiplier: Theming.paddingMultiplier

    // Base button dimensions: 65 when paused, 100 when playing
    readonly property real buttonSize: (root.isPlaying ? 100 : 65) * root.paddingMultiplier
    property real animSize: 65 * root.paddingMultiplier

    // Constant icon size: Lg (22px)
    property real iconSize: Theming.iconSizeLg

    // Morph target shape — derived from isPlaying so it can never be momentarily
    // stale on init (avoids a spurious Cookie6Sided→SoftBurst morph on first
    // show when the button is created with isPlaying: true).
    readonly property var _playTransitionShape: root.isPlaying ? MaterialShape.Shape.SoftBurst : MaterialShape.Shape.Cookie6Sided

    // Spring State Solver
    readonly property real _stiffness: 180
    readonly property real _dampingRatio: 0.99
    readonly property real _visibilityThreshold: 0.005

    readonly property real _springWn: Math.sqrt(_stiffness)
    readonly property real _springWd: _springWn * Math.sqrt(1 - _dampingRatio * _dampingRatio)
    readonly property real _springZa: _dampingRatio * _springWn
    readonly property real _springR: _springZa / _springWd
    readonly property real _springDuration: Math.log(_visibilityThreshold * Math.sqrt(1 - _dampingRatio * _dampingRatio)) / (-_springZa)

    readonly property real _slowSpinDurationSec: 10.0

    // Base texture resolution (display size minus spacing). The Canvas rasterizes at
    // _baseTextureSize * _superSample, then scale shrinks to the displayed size —
    // supersampling keeps the SoftBurst spike tips sharp during slow continuous rotation.
    readonly property real _baseTextureSize: (root.isPlaying ? 100 : 65) * root.paddingMultiplier - 2 * Theming.spacing
    readonly property real _superSample: 2.0

    property real _startSize: 65 * root.paddingMultiplier
    property real _targetSize: 65 * root.paddingMultiplier
    property real _startRotation: 0
    property real _targetRotation: 0

    property bool _springSettled: true
    property real _lastSpinTime: 0

    readonly property bool _windowVisible: root.Window.window ? root.Window.window.visible : false

    // --- Signals --------------------------------------------------------------

    signal clicked

    // --- Helpers --------------------------------------------------------------

    function _mix(c1, c2, ratio) {
        var a = Qt.color(c1);
        var b = Qt.color(c2);
        return Qt.rgba(ratio * a.r + (1 - ratio) * b.r, ratio * a.g + (1 - ratio) * b.g, ratio * a.b + (1 - ratio) * b.b, ratio * a.a + (1 - ratio) * b.a);
    }

    // 360° rotation reveal — no size change, no shape morph. Used by window-visible
    // (gated on isPlaying) and by external callers (e.g. skip buttons in the host).
    function playReveal() {
        if (revealRotation.running)
            revealRotation.stop();
        revealRotation.from = shapeBg.rotation;
        revealRotation.to = shapeBg.rotation + 360;
        revealRotation.start();
    }

    // --- Signal Handlers ------------------------------------------------------

    onIsPlayingChanged: {
        if (revealRotation.running)
            revealRotation.stop();

        root._startSize = root.animSize;

        // FIX: Calculate target directly to bypass QML's lazy binding queue delay
        root._targetSize = (root.isPlaying ? 100 : 65) * root.paddingMultiplier;

        root._startRotation = shapeBg.rotation;

        // FIX: Increment by 180 from the exact previous target to prevent drift on rapid clicks
        root._targetRotation = root._targetRotation + 180;

        root._springSettled = false;
    }

    Component.onCompleted: {
        root.animSize = root.buttonSize;
        root._startSize = root.buttonSize;
        root._targetSize = root.buttonSize;
    }

    on_WindowVisibleChanged: {
        // Open while playing — fire a 360° rotation reveal. No size/shape change.
        if (root._windowVisible && root.isPlaying)
            root.playReveal();
    }

    // --- Dimensions & Layout --------------------------------------------------

    implicitWidth: animSize
    implicitHeight: animSize
    width: animSize
    height: animSize
    transformOrigin: Item.Center

    // --- Timers & Frame Animations --------------------------------------------

    FrameAnimation {
        id: springAnim

        running: !root._springSettled
        onTriggered: {
            // FIX: Built-in elapsedTime gives guaranteed seconds and auto-resets to 0 when stopped
            const t = springAnim.elapsedTime;

            if (t >= root._springDuration) {
                root.animSize = root._targetSize;

                // Cap the rotation to prevent it from growing infinitely in the background
                shapeBg.rotation = root._targetRotation % 360;
                root._targetRotation = root._targetRotation % 360;

                root._springSettled = true;
                return;
            }

            const decay = Math.exp(-root._springZa * t);
            const pos = 1 - decay * (Math.cos(root._springWd * t) + root._springR * Math.sin(root._springWd * t));

            root.animSize = root._startSize + pos * (root._targetSize - root._startSize);
            shapeBg.rotation = root._startRotation + pos * (root._targetRotation - root._startRotation);
        }
    }

    FrameAnimation {
        id: slowSpin

        running: root.isPlaying && root._springSettled && !revealRotation.running
        onRunningChanged: if (running)
            root._lastSpinTime = 0
        onTriggered: {
            const dt = slowSpin.elapsedTime - root._lastSpinTime;
            root._lastSpinTime = slowSpin.elapsedTime;
            shapeBg.rotation += dt * (360.0 / root._slowSpinDurationSec);
        }
    }

    // Open-while-playing rotation reveal — writes shapeBg.rotation only (no size, no morph).
    // Stopped by onIsPlayingChanged so the spring takes over cleanly if toggled mid-spin.
    NumberAnimation {
        id: revealRotation

        target: shapeBg
        property: "rotation"
        duration: Theming.motionDurationSlowSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.motionCurveDefaultSpatial
    }

    // --- Background shape -----------------------------------------------------

    MaterialShape {
        id: shapeBg

        // 1. FIXED: Hardcode the canvas texture to its final target sizes.
        // This prevents the Canvas from constantly thrashing and redrawing its path loop on the CPU.
        // Supersample at _superSample (2x) so slow rotation stays sharp — see _baseTextureSize.
        width: root._baseTextureSize * root._superSample
        height: width
        implicitSize: width

        // 2. FIXED: Map the spring size down to a scale factor.
        // Scene Graph transformations are handled directly by the GPU, ensuring perfectly smooth edges.
        scale: (root.animSize - 2 * Theming.spacing) / root._baseTextureSize / root._superSample

        // 3. FIXED: Keep your structural layout locked in place
        x: (root.width - width) / 2
        y: (root.height - height) / 2

        // 1. Tell the Scene Graph to smooth the texture interpolation
        antialiasing: true
        smooth: true

        // 2. Force high-quality multi-sampled rendering.
        // This renders the shape into a pristine off-screen buffer
        // before rotating/scaling it, completely eliminating jagged straight edges.
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4

        shape: root._playTransitionShape
        transformOrigin: Item.Center

        color: {
            if (root.isPlaying) {
                if (root.clickable && ma.containsPress)
                    return root._mix(Theming.primary, Theming.primaryOn, 0.7);
                if (root.clickable && ma.containsMouse)
                    return root._mix(Theming.primary, Theming.primaryOn, 0.87);
                return Theming.primary;
            } else {
                if (root.clickable && ma.containsPress)
                    return root._mix(Theming.secondaryContainer, Theming.secondaryContainerOn, 0.54);
                if (root.clickable && ma.containsMouse)
                    return root._mix(Theming.secondaryContainer, Theming.secondaryContainerOn, 0.9);
                return Theming.secondaryContainer;
            }
        }

        // Disable or override the implicit Canvas path duration if it fights the spring scale
        animation: NumberAnimation {
            duration: 250
            easing.type: Easing.OutCubic
        }

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    // --- Ripple ---------------------------------------------------------------

    MatusRipple {
        id: ripple

        anchors.fill: shapeBg
        scale: shapeBg.scale
        rotation: shapeBg.rotation
        transformOrigin: Item.Center
        rippleColor: root.isPlaying ? Theming.primaryOn : Theming.secondaryContainerOn
        z: 1

        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: shapeBg
            maskSpreadAtMin: 1
            maskThresholdMin: 0.5
        }
    }

    // --- Icon -----------------------------------------------------------------

    MatusIcon {
        // FIX: Remove width/height bindings to parent.
        // Let it size naturally, and use anchors to center the item.
        anchors.centerIn: parent

        text: root.isPlaying ? "pause" : "play_arrow"
        color: root.isPlaying ? Theming.primaryOn : Theming.secondaryContainerOn
        font.pixelSize: root.iconSize

        // FIX: You can remove horizontalAlignment and verticalAlignment
        // since the bounding box is no longer larger than the text itself.

        z: 2

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    // --- Mouse area -----------------------------------------------------------

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: function (mouse) {
            if (root.clickable) {
                var mapped = ma.mapToItem(ripple, mouse.x, mouse.y);
                ripple.triggerRipple(mapped.x, mapped.y);
            } else {
                mouse.accepted = false;
            }
        }
        onClicked: {
            if (root.clickable) {
                root.clicked();
            }
        }
    }
}

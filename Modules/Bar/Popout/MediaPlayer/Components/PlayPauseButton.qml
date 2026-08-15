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

    // --- Public API ---
    property bool isPlaying: false
    property bool clickable: true
    property bool revealActive: true
    property real paddingMultiplier: Theming.paddingMultiplier

    // --- Spring Model ---
    readonly property real stiffness: 180
    readonly property real dampingRatio: 0.99
    readonly property real visibilityThreshold: 0.005

    readonly property real springWn: Math.sqrt(stiffness)
    readonly property real springWd: springWn * Math.sqrt(1 - dampingRatio * dampingRatio)
    readonly property real springZa: dampingRatio * springWn
    readonly property real springR: springZa / springWd
    readonly property real springDuration: Math.log(visibilityThreshold * Math.sqrt(1 - dampingRatio * dampingRatio)) / (-springZa)

    readonly property real slowSpinDurationSec: 10.0

    // --- Local State ---
    // Base button dimensions: 65 when paused, 100 when playing
    readonly property real buttonSize: (root.isPlaying ? 100 : 65) * root.paddingMultiplier
    property real animSize: 65 * root.paddingMultiplier

    // Constant icon size: Lg (22px)
    property real iconSize: Theming.iconSizeLg

    // Morph target shape — derived from isPlaying so it can never be momentarily
    // stale on init (avoids a spurious Cookie6Sided→SoftBurst morph on first
    // show when the button is created with isPlaying: true).
    readonly property var playTransitionShape: root.isPlaying ? MaterialShape.Shape.SoftBurst : MaterialShape.Shape.Cookie6Sided

    // Canvas texture resolution (display size minus spacing). The Canvas rasterizes at
    // baseTextureSize * superSample, then scale shrinks to the displayed size —
    // supersampling keeps the SoftBurst spike tips sharp during slow continuous rotation.
    readonly property real baseTextureSize: (root.isPlaying ? 100 : 65) * root.paddingMultiplier - 2 * Theming.spacing
    readonly property real superSample: 2.0

    property real startSize: 65 * root.paddingMultiplier
    property real targetSize: 65 * root.paddingMultiplier
    property real startRotation: 0
    property real targetRotation: 0

    property bool springSettled: true
    property real lastSpinTime: 0

    signal clicked

    // 360° rotation reveal — no size change, no shape morph. Used by window-visible
    // (gated on isPlaying) and by external callers (e.g. skip buttons in the host).
    function playReveal() {
        if (revealRotation.running)
            revealRotation.stop();
        revealRotation.from = shapeBg.rotation;
        revealRotation.to = shapeBg.rotation + 360;
        revealRotation.start();
    }

    onIsPlayingChanged: {
        if (revealRotation.running)
            revealRotation.stop();

        root.startSize = root.animSize;

        // Calculate target directly to bypass QML's lazy binding queue delay
        root.targetSize = (root.isPlaying ? 100 : 65) * root.paddingMultiplier;

        root.startRotation = shapeBg.rotation;

        // Increment by 180 from the exact previous target to prevent drift on rapid clicks
        root.targetRotation = root.targetRotation + 180;

        root.springSettled = false;
    }

    Component.onCompleted: {
        root.animSize = root.buttonSize;
        root.startSize = root.buttonSize;
        root.targetSize = root.buttonSize;
    }

    onRevealActiveChanged: {
        // Open while playing — fire a 360° rotation reveal. No size/shape change.
        if (root.revealActive && root.isPlaying)
            root.playReveal();
    }

    implicitWidth: animSize
    implicitHeight: animSize
    width: animSize
    height: animSize
    transformOrigin: Item.Center

    // Spring solver — animSize/rotation written per frame from the analytical
    // underdamped response, so no Behaviors are involved.
    FrameAnimation {
        id: springAnim

        running: !root.springSettled
        onTriggered: {
            // Built-in elapsedTime gives guaranteed seconds and auto-resets to 0 when stopped
            const t = springAnim.elapsedTime;

            if (t >= root.springDuration) {
                root.animSize = root.targetSize;

                // Cap the rotation to prevent it from growing infinitely in the background
                shapeBg.rotation = root.targetRotation % 360;
                root.targetRotation = root.targetRotation % 360;

                root.springSettled = true;
                return;
            }

            const decay = Math.exp(-root.springZa * t);
            const pos = 1 - decay * (Math.cos(root.springWd * t) + root.springR * Math.sin(root.springWd * t));

            root.animSize = root.startSize + pos * (root.targetSize - root.startSize);
            shapeBg.rotation = root.startRotation + pos * (root.targetRotation - root.startRotation);
        }
    }

    // Continuous rotation while playing. Gated on revealActive so it never ticks
    // while the popout is hidden (FrameAnimation ignores visibility).
    FrameAnimation {
        id: slowSpin

        running: root.revealActive && root.isPlaying && root.springSettled && !revealRotation.running
        onRunningChanged: if (running)
            root.lastSpinTime = 0
        onTriggered: {
            const dt = slowSpin.elapsedTime - root.lastSpinTime;
            root.lastSpinTime = slowSpin.elapsedTime;
            shapeBg.rotation += dt * (360.0 / root.slowSpinDurationSec);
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

    // Background shape — canvas texture is hardcoded to the final target sizes
    // (prevents Canvas path-loop redraw thrash on the CPU); the spring animates
    // a GPU-side scale factor instead. Layout stays pinned via x/y centering.
    MaterialShape {
        id: shapeBg

        width: root.baseTextureSize * root.superSample
        height: width
        implicitSize: width

        scale: (root.animSize - 2 * Theming.spacing) / root.baseTextureSize / root.superSample

        x: (root.width - width) / 2
        y: (root.height - height) / 2

        // Layer + multisample renders into a pristine off-screen buffer before
        // rotating/scaling — eliminates jagged straight edges.
        antialiasing: true
        smooth: true
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4

        shape: root.playTransitionShape
        transformOrigin: Item.Center

        color: {
            if (root.isPlaying) {
                if (root.clickable && ma.containsPress)
                    return Theming.mix(Theming.primary, Theming.primaryOn, 0.7);
                if (root.clickable && ma.containsMouse)
                    return Theming.mix(Theming.primary, Theming.primaryOn, 0.87);
                return Theming.primary;
            } else {
                if (root.clickable && ma.containsPress)
                    return Theming.mix(Theming.secondaryContainer, Theming.secondaryContainerOn, 0.54);
                if (root.clickable && ma.containsMouse)
                    return Theming.mix(Theming.secondaryContainer, Theming.secondaryContainerOn, 0.9);
                return Theming.secondaryContainer;
            }
        }

        // Override the implicit Canvas path duration if it fights the spring scale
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

    // Sized naturally by the text; centered via anchors (no oversized bounding box)
    MatusIcon {
        anchors.centerIn: parent

        text: root.isPlaying ? "pause" : "play_arrow"
        color: root.isPlaying ? Theming.primaryOn : Theming.secondaryContainerOn
        font.pixelSize: root.iconSize
        z: 2

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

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
            if (root.clickable)
                root.clicked();
        }
    }
}

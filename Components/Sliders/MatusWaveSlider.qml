pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.Core

// Material 3 Expressive Wave Slider (Figma Spec Geometry)
// Features: 16px thick track, 4x44 pill handle, 6px track gaps,
// asymmetric track radii (8px outer, 2px inner), flatten-on-pause.
Item {
    id: root

    enum Variant {
        XS,
        S,
        M,
        L
    }

    // --- Public API ---
    property real value: 0
    property real from: 0
    property real to: 100
    property bool isPlaying: false
    property bool seekEnabled: true
    property int variant: MatusWaveSlider.Variant.M

    // --- Wave Math ---
    property int frequency: 6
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

    Behavior on currentAmp {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.OutCubic
        }
    }

    // Active track thinness — wave stroke + caps render thinner than the remaining
    // track while waving, matching it when paused. 0.6 = 60% of lineWidth.
    property real activeLineWidth: isPlaying ? lineWidth * 0.6 : lineWidth

    Behavior on activeLineWidth {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.OutCubic
        }
    }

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
    readonly property real _waveOffsetX: {
        var r = root._phase / root._k;
        var m = root.wavelength;
        r = r % m;
        return r < 0 ? -(r + m) : -r;
    }

    readonly property bool _windowVisible: root.Window.window ? root.Window.window.visible : false

    signal seekRequested(real position)

    function snap(v) {
        return Math.round(v * dpr) / dpr;
    }

    function waveY(x) {
        return root.height / 2 + root.currentAmp * Math.sin(root._k * x + root._phase);
    }

    function buildStaticWave() {
        var start = snap(root.lineWidth / 2) - 2 * root.wavelength;
        var end = root.width + 2 * root.wavelength;
        if (end <= start) {
            waveSvg.path = "";
            return;
        }

        var halfPeriod = root.wavelength / 2;
        var midY = root.height / 2;
        var x0 = start;
        var d = "M " + x0 + " " + (midY + root.currentAmp * Math.sin(root._k * x0));

        while (x0 < end) {
            var x1 = Math.min(x0 + halfPeriod, end);
            var dx = x1 - x0;
            var yA = midY + root.currentAmp * Math.sin(root._k * x0);
            var yB = midY + root.currentAmp * Math.sin(root._k * x1);
            var dyA = root.currentAmp * Math.cos(root._k * x0) * root._k;
            var dyB = root.currentAmp * Math.cos(root._k * x1) * root._k;
            var c1x = x0 + dx / 3;
            var c1y = yA + (dyA * dx) / 3;
            var c2x = x1 - dx / 3;
            var c2y = yB - (dyB * dx) / 3;
            d += " C " + c1x + " " + c1y + " " + c2x + " " + c2y + " " + x1 + " " + yB;
            x0 = x1;
        }
        waveSvg.path = d;
    }

    implicitHeight: Math.max(amplitude * 2 + lineWidth, _handleBaseHeight)

    onWidthChanged: Qt.callLater(buildStaticWave)
    onHeightChanged: Qt.callLater(buildStaticWave)
    onCurrentAmpChanged: Qt.callLater(buildStaticWave)
    onWavelengthChanged: Qt.callLater(buildStaticWave)
    Component.onCompleted: buildStaticWave()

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

    // --- Active Wave Track (Left, bounded by X-axis but Y-axis overflows for the wave) ---

    // Static Start Cap left hand side of wave (clipped to fill width and grows from into full cap)
    Item {
        width: root._filledWidth
        height: root.height
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        visible: root._filledWidth > 0

        Rectangle {
            width: snap(root.activeLineWidth)
            height: snap(root.activeLineWidth)
            radius: root.activeLineWidth / 2
            color: root.fillColor
            x: 0
            // Lock Y exactly to where the wave enters the clipping zone (x = 8)
            y: root.waveY(root._trackOuterRadius) - height / 2
        }
    }

    // The Clipped Wave Container
    Item {
        id: filledClip

        // Start clip exactly at the center of the left cap
        x: root._trackOuterRadius
        width: Math.max(0, root._filledWidth - root._trackOuterRadius)
        visible: root._filledWidth > root._trackOuterRadius

        // Make the container as tall as root to allow wave amplitude to move without Y-clipping
        anchors.verticalCenter: parent.verticalCenter
        height: root.height
        clip: true

        Shape {
            id: waveShape

            anchors.verticalCenter: parent.verticalCenter
            height: root.height
            width: parent.width + 4 * root.wavelength

            // Shift the path left by the mask offset so the visual math stays aligned
            x: root._waveOffsetX - root._trackOuterRadius
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.fillColor
                strokeWidth: snap(root.activeLineWidth)
                capStyle: ShapePath.FlatCap
                fillColor: "transparent"

                PathSvg {
                    id: waveSvg
                    path: ""
                }

                Behavior on strokeColor {
                    ColorAnimation {
                        duration: Theming.motionDurationDefaultEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveDefaultEffects
                    }
                }
            }
        }
    }

    // Trailing Cap (semicircle right edge — mirrors start cap, tracks active thickness)
    Rectangle {
        width: root.activeLineWidth / 2
        height: snap(root.activeLineWidth)

        // Fully rounded right edge (semicircle), straight left connects to wave
        radius: root.activeLineWidth / 2
        topLeftRadius: 0
        bottomLeftRadius: 0
        topRightRadius: root.activeLineWidth / 2
        bottomRightRadius: root.activeLineWidth / 2

        color: root.fillColor
        x: root._filledWidth - width
        // Lock Y exactly to where the wave ends horizontally
        y: root.waveY(root._filledWidth) - height / 2
        visible: root._filledWidth > root._trackOuterRadius
        z: 2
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

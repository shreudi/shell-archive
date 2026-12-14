pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations

// Audio frequency visualiser rendered entirely on the GPU via ShaderEffect.
// Embedded at the bottom of the background widgets surface.
Item {
    id: root

    // Catalog tile preview: simulated bars at fixed tile size, never retains cava
    property bool preview: false

    // --- Layout & Geometry ---
    readonly property real frameInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property var palette: Theming.visualiserPalette(MatusConfig.visualiser.color)
    readonly property real fullscreenHeight: Window.window ? Window.window.height : Screen.height

    // --- Local State ---
    property bool sleeping: !MatusCavaService.active

    // Sound-driven cava hold
    property bool cavaRetained: false
    readonly property bool soundActive: !MatusCavaService.isSilent || (MatusMprisService.activePlayer && MatusMprisService.activePlayer.isPlaying)

    function syncRetain() {
        if (root.preview)
            return
        if (soundActive) {
            silenceTimer.stop()
            if (!cavaRetained) {
                cavaRetained = true
                MatusCavaService.retain()
            }
            return
        }

        if (cavaRetained && !silenceTimer.running)
            silenceTimer.restart()
    }

    function sleep() {
        if (root.preview)
            return
        fadeAnim.to = 0
        fadeAnim.restart()
    }

    function wake() {
        if (root.preview)
            return
        root.sleeping = false
        fadeAnim.to = 1
        fadeAnim.restart()
    }

    implicitWidth: root.preview ? 300 : 0
    implicitHeight: root.preview ? 140 : (root.sleeping ? 0 : root.fullscreenHeight)

    onSoundActiveChanged: root.syncRetain()

    Component.onCompleted: {
        if (root.preview)
            root.sleeping = false
        root.syncRetain()
        if (!root.preview && !MatusCavaService.active)
            contentRoot.opacity = 0
    }

    Component.onDestruction: {
        if (root.cavaRetained)
            MatusCavaService.release()
    }

    Timer {
        id: silenceTimer

        interval: 7000
        onTriggered: {
            if (root.cavaRetained && !root.soundActive) {
                root.cavaRetained = false
                MatusCavaService.release()
            }
        }
    }

    Connections {
        function onActiveChanged() {
            if (MatusCavaService.active)
                root.wake()
            else
                root.sleep()
        }

        target: MatusCavaService
    }

    Item {
        id: contentRoot

        anchors.fill: parent
        opacity: 1

        MatusAnim {
            id: fadeAnim

            type: MatusAnim.SlowEffects
            target: contentRoot
            property: "opacity"

            onStopped: {
                if (contentRoot.opacity === 0)
                    root.sleeping = true
            }
        }

        // GPU visualiser content loader destroyed while sleeping to free GPU resources
        Loader {
            id: gpuLoader

            anchors.fill: parent
            active: !root.sleeping
            sourceComponent: gpuVisualiserComp
        }
    }

    // --- GPU Visualiser Pipeline ---
    Component {
        id: gpuVisualiserComp

        Item {
            id: gpuContent

            readonly property bool _animated: MatusConfig.visualiser.style === "glow" || root.preview

            // Simulated spectrum for catalog previews (reused buffer, rebuilt only on bar-count change)
            property var _simData: []
            property real _simTime: 0

            // Smoothed per-bar values + beat energy for the animated style,
            // mirrored from vacuited's VisualiserView (attack 45ms, decay 220ms,
            // gamma 0.92, sub-bass transient beat detection at 0.5 reactivity)
            property var _smoothData: []
            property real _prevBass: 0
            property real _beatEnergy: 0

            function _updateSmoothed(dtSec) {
                const bars = root.preview ? gpuContent._simData : MatusCavaService.cavaData
                const n = bars.length
                if (_smoothData.length !== n) {
                    _smoothData = new Array(n)
                    for (let k = 0; k < n; k++)
                        _smoothData[k] = 0
                    _prevBass = 0
                }
                if (n === 0)
                    return
                const dtMs = Math.min(100, Math.max(0.5, dtSec * 1000))
                const attackAlpha = 1 - Math.exp(-dtMs / 15)
                const decayAlpha = 1 - Math.exp(-dtMs / 73.3)
                const gain = MatusConfig.visualiser.gain

                let bassSum = 0
                const bassBins = n < 4 ? n : 4
                for (let i = 0; i < bassBins; i++)
                    bassSum += bars[i]
                bassSum /= bassBins
                const bassDelta = bassSum - _prevBass
                _prevBass = bassSum
                if (bassDelta > 0.08)
                    _beatEnergy = Math.max(_beatEnergy, Math.min(1, bassDelta * 3.2) * 0.5)
                _beatEnergy *= Math.exp(-dtMs / 140)
                if (_beatEnergy < 0.001)
                    _beatEnergy = 0
                shaderItem.beatEnergy = _beatEnergy

                for (let i = 0; i < n; i++) {
                    const raw = bars[i] * gain
                    const target = raw > 0 ? Math.min(1, Math.pow(raw, 0.92)) : 0
                    const diff = target - _smoothData[i]
                    const alpha = diff > 0 ? attackAlpha : decayAlpha
                    if (Math.abs(diff) > 0.0005)
                        _smoothData[i] += diff * alpha
                    else
                        _smoothData[i] = target
                }
            }

            function _genSimData() {
                const wanted = Math.max(1, MatusCavaService.effectiveBars)
                if (gpuContent._simData.length !== wanted) {
                    gpuContent._simData = new Array(wanted)
                    for (let i = 0; i < wanted; i++)
                        gpuContent._simData[i] = 0
                }
                const t = gpuContent._simTime
                const n = gpuContent._simData.length
                for (let i = 0; i < n; i++) {
                    const f = i / n
                    const v = 0.42 + 0.30 * Math.sin(t * 2.1 + i * 0.55) * Math.sin(t * 0.9 + f * 6.0) + 0.16 * Math.sin(t * 5.3 + i * 1.7)
                    gpuContent._simData[i] = Math.max(0.05, Math.min(1, v * (1.05 - f * 0.55)))
                }
            }

            anchors.fill: parent

            Canvas {
                id: dataCanvas

                readonly property var greys: {
                    const g = new Array(256)
                    for (let i = 0; i < 256; i++) {
                        const f = i / 255
                        g[i] = Qt.rgba(f, f, f, 1)
                    }
                    return g
                }
                property bool paintedZero: false

                width: Math.max(1, MatusCavaService.cavaData.length > 0 ? MatusCavaService.cavaData.length : MatusCavaService.effectiveBars)
                height: 1
                visible: false

                renderTarget: Canvas.Image
                renderStrategy: Canvas.Cooperative

                onPaint: {
                    const ctx = getContext("2d")
                    const bars = gpuContent._animated ? gpuContent._smoothData : MatusCavaService.cavaData
                    const n = bars.length
                    const g = dataCanvas.greys
                    const gain = gpuContent._animated ? 1.0 : MatusConfig.visualiser.gain
                    if (n === 0 || (!root.preview && MatusCavaService.isSilent)) {
                        ctx.fillStyle = g[0]
                        ctx.fillRect(0, 0, width, 1)
                        dataCanvas.paintedZero = true
                    } else {
                        dataCanvas.paintedZero = false
                        for (let i = 0; i < n; i++) {
                            const b = bars[i] * gain
                            const v = b <= 0 ? 0 : b >= 1 ? 255 : (b * 255) | 0
                            ctx.fillStyle = g[v]
                            ctx.fillRect(i, 0, 1, 1)
                        }
                    }
                    dataTexSource.scheduleUpdate()
                }

                Component.onCompleted: requestPaint()

                Connections {
                    function onCavaDataChanged() {
                        if (gpuContent._animated)
                            return
                        if (MatusCavaService.isSilent && dataCanvas.paintedZero)
                            return
                        dataCanvas.requestPaint()
                    }

                    target: MatusCavaService
                }
            }

            ShaderEffectSource {
                id: dataTexSource

                sourceItem: dataCanvas
                hideSource: true
                smooth: false
                live: false
            }

            // Time driver for the animated glow style (and catalog previews,
            // which animate simulated bars); live bar styles are cava-frame
            // driven and leave the shader idle between updates
            FrameAnimation {
                id: timeDriver

                property real _accum: 0

                running: root.preview || shaderItem._style === "glow"
                onTriggered: {
                    _accum += frameTime
                    if (root.preview)
                        gpuContent._simTime += frameTime
                    const minStep = 1.0 / Math.max(15, MatusConfig.visualiser.fps)
                    if (_accum >= minStep) {
                        if (root.preview)
                            gpuContent._genSimData()
                        gpuContent._updateSmoothed(_accum)
                        dataCanvas.requestPaint()
                        shaderItem.time += _accum
                        _accum = 0
                    }
                }
            }

            ShaderEffect {
                id: shaderItem

                readonly property string _style: MatusConfig.visualiser.style

                property variant dataTex: dataTexSource
                property real itemWidth: width
                property real itemHeight: height
                property int barCount: Math.max(1, MatusCavaService.cavaData.length > 0 ? MatusCavaService.cavaData.length : MatusCavaService.effectiveBars)
                property int styleMode: MatusConfig.visualiser.style === "wave_outlined" ? 1 : MatusConfig.visualiser.style === "wave" ? 2 : 0
                property real inset: root.frameInset
                property real amplitudeScale: 0.8
                property real rounding: MatusConfig.visualiser.rounding * Theming.radiusMultiplier
                property real spacing: MatusConfig.visualiser.spacing * Theming.spacingMultiplier
                property color colorMain: Theming.withAlpha(root.palette.colors[0], 0.7)
                property color colorAlt: Theming.withAlpha(root.palette.colors[1], 0.7)
                property real time: 0
                property real beatEnergy: 0
                property real brightness: MatusConfig.visualiser.brightness
                // Glow uniforms carry 0.75 alpha (vs cava.frag's 0.7) for stronger ambient bloom; names must match each shader's uniform block
                property color colorPrimary: Theming.withAlpha(root.palette.colors[0], 0.75)
                property color colorSecondary: Theming.withAlpha(root.palette.colors[1], 0.75)
                property color colorAccent: Theming.withAlpha(Theming.tertiary, 0.75)

                anchors.fill: parent
                blending: true
                fragmentShader: Qt.resolvedUrl(_style === "glow" ? "../../../../Shaders/qsb/cava_glow.frag.qsb" : "../../../../Shaders/qsb/cava.frag.qsb")

                onStatusChanged: {
                    if (status === ShaderEffect.Error)
                        MatusLogger.error("Cav", "Shader error: " + log)
                }
            }
        }
    }
}

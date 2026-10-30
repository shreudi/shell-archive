pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations

// Audio frequency visualiser rendered entirely on the GPU via ShaderEffect.
// Embedded at the bottom of the background widgets surface.
Item {
    id: root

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
        if (soundActive) {
            silenceTimer.stop();
            if (!cavaRetained) {
                cavaRetained = true;
                MatusCavaService.retain();
            }
            return;
        }

        if (cavaRetained && !silenceTimer.running)
            silenceTimer.restart();
    }

    function sleep() {
        fadeAnim.to = 0;
        fadeAnim.restart();
    }

    function wake() {
        root.sleeping = false;
        fadeAnim.to = 1;
        fadeAnim.restart();
    }

    implicitHeight: root.sleeping ? 0 : root.fullscreenHeight

    onSoundActiveChanged: root.syncRetain()

    Component.onCompleted: {
        root.syncRetain();
        if (!MatusCavaService.active)
            contentRoot.opacity = 0;
    }

    Component.onDestruction: {
        if (root.cavaRetained)
            MatusCavaService.release();
    }

    Timer {
        id: silenceTimer

        interval: 7000
        onTriggered: {
            if (root.cavaRetained && !root.soundActive) {
                root.cavaRetained = false;
                MatusCavaService.release();
            }
        }
    }

    Connections {
        function onActiveChanged() {
            if (MatusCavaService.active)
                root.wake();
            else
                root.sleep();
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
                    root.sleeping = true;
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
            anchors.fill: parent

            Canvas {
                id: dataCanvas

                readonly property var greys: {
                    const g = new Array(256);
                    for (let i = 0; i < 256; i++) {
                        const f = i / 255;
                        g[i] = Qt.rgba(f, f, f, 1);
                    }
                    return g;
                }
                property bool paintedZero: false

                width: Math.max(1, MatusCavaService.cavaData.length > 0 ? MatusCavaService.cavaData.length : MatusCavaService.effectiveBars)
                height: 1
                visible: false

                renderTarget: Canvas.Image
                renderStrategy: Canvas.Cooperative

                onPaint: {
                    const ctx = getContext("2d");
                    const bars = MatusCavaService.cavaData;
                    const n = bars.length;
                    const g = dataCanvas.greys;
                    const gain = MatusConfig.visualiser.gain;
                    if (n === 0 || MatusCavaService.isSilent) {
                        ctx.fillStyle = g[0];
                        ctx.fillRect(0, 0, width, 1);
                        dataCanvas.paintedZero = true;
                    } else {
                        dataCanvas.paintedZero = false;
                        for (let i = 0; i < n; i++) {
                            const b = bars[i] * gain;
                            const v = b <= 0 ? 0 : b >= 1 ? 255 : (b * 255) | 0;
                            ctx.fillStyle = g[v];
                            ctx.fillRect(i, 0, 1, 1);
                        }
                    }
                    dataTexSource.scheduleUpdate();
                }

                Component.onCompleted: requestPaint()

                Connections {
                    function onCavaDataChanged() {
                        if (MatusCavaService.isSilent && dataCanvas.paintedZero)
                            return;
                        dataCanvas.requestPaint();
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

            ShaderEffect {
                id: shaderItem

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

                anchors.fill: parent
                blending: true
                fragmentShader: Qt.resolvedUrl("../../../../Shaders/qsb/cava.frag.qsb")

                onStatusChanged: {
                    if (status === ShaderEffect.Error)
                        MatusLogger.error("Cav", "Shader error: " + log);
                }
            }
        }
    }
}

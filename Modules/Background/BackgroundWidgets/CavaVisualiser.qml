pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen audio frequency visualizer rendered entirely on the GPU via ShaderEffect.
// Sits at WlrLayer.Bottom above wallpaper but below shell surfaces.
//
// Performance:
// 1. GPU ShaderEffect with Catmull-Rom spline wave and antialiased pill bars.
// 2. 1-pixel-high data texture (Canvas 1xN) uploads frequency levels in <0.02ms.
// 3. Auto-sleep: fades out and unloads GPU pipeline after 3s of silence.
// 4. Destroyed on fullscreen monitors to save GPU/CPU during gaming/video.
Variants {
    id: root

    model: Quickshell.screens

    // --- Per-Screen Variant ---

    Loader {
        id: loader

        required property var modelData
        property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitor ? monitor.name : "")

        active: !fullscreen

        sourceComponent: PanelWindow {
            id: vis

            // --- Layout & Geometry ---
            readonly property real frameInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0
            readonly property var palette: Theming.visualizerPalette(MatusConfig.visualizerColor)

            // --- Local State ---
            property bool sleeping: !MatusCavaService.active

            function sleep() {
                fadeAnim.to = 0;
                fadeAnim.restart();
            }

            function wake() {
                vis.sleeping = false;
                fadeAnim.to = 1;
                fadeAnim.restart();
            }

            screen: loader.modelData
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "matushell:visualizer"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            implicitHeight: vis.sleeping ? 1 : 450
            anchors {
                left: true
                right: true
                bottom: true
            }

            mask: Region {
                item: maskRect
                intersection: Intersection.Xor
            }

            Component.onCompleted: {
                MatusCavaService.retain();
                if (!MatusCavaService.active) {
                    vis.sleeping = true;
                    contentRoot.opacity = 0;
                }
            }
            Component.onDestruction: MatusCavaService.release()

            // Click-through mask item
            Rectangle {
                id: maskRect

                anchors.fill: parent
                color: "transparent"
            }

            Connections {
                function onActiveChanged() {
                    if (MatusCavaService.active)
                        vis.wake();
                    else
                        vis.sleep();
                }

                target: MatusCavaService
            }

            // Content item with opacity support (PanelWindow does not support opacity)
            Item {
                id: contentRoot

                anchors.fill: parent
                opacity: 1

                NumberAnimation {
                    id: fadeAnim

                    target: contentRoot
                    property: "opacity"
                    duration: Theming.motionDurationSlowEffects
                    easing.type: Easing.OutQuad

                    onStopped: {
                        if (contentRoot.opacity === 0)
                            vis.sleeping = true;
                    }
                }

                // GPU visualizer content loader — destroyed while sleeping to free GPU resources
                Loader {
                    id: gpuLoader

                    anchors.fill: parent
                    active: !vis.sleeping
                    sourceComponent: gpuVisualizerComp
                }
            }

            // --- GPU Visualizer Pipeline ---

            Component {
                id: gpuVisualizerComp

                Item {
                    anchors.fill: parent

                    // 1-pixel-high data texture canvas: renders bar levels as grayscale pixels into FBO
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

                        width: Math.max(1, MatusCavaService.cavaData.length > 0 ? MatusCavaService.cavaData.length : MatusCavaService.effectiveBars)
                        height: 1
                        visible: false

                        renderTarget: Canvas.FramebufferObject
                        renderStrategy: Canvas.Cooperative

                        onPaint: {
                            const ctx = getContext("2d");
                            const bars = MatusCavaService.cavaData;
                            const n = bars.length;
                            const g = dataCanvas.greys;
                            const gain = MatusConfig.visualizerGain;
                            if (n === 0) {
                                ctx.fillStyle = g[0];
                                ctx.fillRect(0, 0, width, 1);
                            } else {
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
                        property int styleMode: MatusConfig.visualizerStyle === "wave_outlined" ? 1 : MatusConfig.visualizerStyle === "wave" ? 2 : 0
                        property real inset: vis.frameInset
                        property real amplitudeScale: 0.8
                        property real rounding: MatusConfig.visualizerRounding * Theming.radiusMultiplier
                        property real spacing: MatusConfig.visualizerSpacing * Theming.spacingMultiplier
                        property color colorMain: Theming.withAlpha(vis.palette.main, 0.7)
                        property color colorAlt: Theming.withAlpha(vis.palette.alt, 0.7)

                        anchors.fill: parent
                        blending: true
                        fragmentShader: Qt.resolvedUrl("../../../Shaders/qsb/cava.frag.qsb")

                        onStatusChanged: {
                            if (status === ShaderEffect.Error)
                                MatusLogger.error("Cav", "Shader error: " + log);
                        }
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen audio frequency mountain-wave visualizer.
// Sits at WlrLayer.Bottom — above the wallpaper (Background layer) but below
// all application windows and the rest of the shell (Top/Overlay layers).
// Fully click-through: a Region XOR mask removes all input capture.
//
// Destroyed on fullscreen (Loader deactivates → release() → cava stops) so
// cava doesn't consume CPU during gaming or fullscreen video.
Variants {
    id: root

    model: Quickshell.screens

    // ---

    Loader {
        id: loader

        required property var modelData
        property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitor ? monitor.name : "")

        active: !fullscreen

        sourceComponent: PanelWindow {
            id: vis

            // In connected mode the opaque frame ring covers the outer screen edge.
            // The wave draws within the inner area so nothing leaks behind the ring.
            readonly property real _frameInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0

            screen: loader.modelData
            // Bottom layer: above WlrLayer.Background (wallpaper), below everything else.
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "matushell:visualizer"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            // Ignore exclusive zones — don't push application windows up.
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            // Height is a fixed visual band. Not a UI element, so no token scaling.
            implicitHeight: 200
            anchors {
                left: true
                right: true
                bottom: true
            }
            // XOR mask against a same-size transparent rect yields an empty input
            // region → entire window surface is click-through.
            mask: Region {
                item: maskRect
                intersection: Intersection.Xor
            }

            Component.onCompleted: MatusCavaService.retain()
            Component.onDestruction: MatusCavaService.release()

            // ---

            Rectangle {
                id: maskRect

                anchors.fill: parent
                color: "transparent"
            }

            Canvas {
                id: canvas

                // Visual amplitude cap — wave occupies at most 80% of the visible height.
                readonly property real _amplitudeScale: 0.8

                // Draws a filled smooth wave silhouette from frequency bar data.
                // Uses quadraticCurveTo through bar midpoints for organic smoothing.
                // isShadow=true: translucent offset pass; isShadow=false: gradient pass.
                // In connected mode, drawing is inset by frameThickness on all sides
                // so the wave sits within the frame ring's inner area.
                function drawMountainWave(ctx, data, isShadow) {
                    if (data.length < 2)
                        return;

                    var inset = vis._frameInset;
                    var drawWidth = width - 2 * inset;
                    var visibleHeight = height - inset;
                    var drawHeight = visibleHeight * _amplitudeScale;
                    var baseY = visibleHeight;

                    ctx.beginPath();

                    if (isShadow) {
                        ctx.globalAlpha = 0.15;
                        ctx.save();
                        ctx.translate(inset, -6);
                        ctx.scale(1.01, 1.02);
                    } else {
                        ctx.globalAlpha = 1.0;
                        // Vertical gradient: inversePrimary at top → primary at bottom,
                        // both at 0.7 alpha. Matches Caelestia's tamed palette.
                        var grad = ctx.createLinearGradient(0, baseY - drawHeight, 0, baseY);
                        grad.addColorStop(0, Theming.withAlpha(Theming.inversePrimary, 0.7));
                        grad.addColorStop(1, Theming.withAlpha(Theming.primary, 0.7));
                        ctx.fillStyle = grad;
                    }

                    ctx.moveTo(inset, baseY);
                    ctx.lineTo(inset, baseY - data[0] * drawHeight);

                    var barWidth = drawWidth / (data.length - 1);
                    for (var i = 0; i < data.length - 1; i++) {
                        var xCurr = inset + i * barWidth;
                        var yCurr = baseY - data[i] * drawHeight;
                        var xNext = inset + (i + 1) * barWidth;
                        var yNext = baseY - data[i + 1] * drawHeight;
                        ctx.quadraticCurveTo(xCurr, yCurr, (xCurr + xNext) / 2, (yCurr + yNext) / 2);
                    }

                    ctx.lineTo(inset + (data.length - 1) * barWidth, baseY - data[data.length - 1] * drawHeight);
                    ctx.lineTo(inset + drawWidth, baseY);
                    ctx.closePath();
                    ctx.fill();

                    if (isShadow)
                        ctx.restore();
                }

                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    drawMountainWave(ctx, MatusCavaService.cavaData, true);
                    drawMountainWave(ctx, MatusCavaService.cavaData, false);
                }

                Connections {
                    function onCavaDataChanged() {
                        canvas.requestPaint();
                    }

                    target: MatusCavaService
                }
            }
        }
    }
}

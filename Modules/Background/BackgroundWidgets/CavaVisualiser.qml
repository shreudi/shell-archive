pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen audio frequency mountain-wave visualizer.
// Sits at WlrLayer.Bottom
// Rended above the wallpaper (Background layer) but below
// all application windows and the rest of the shell (Top/Overlay layers).
// Fully click-through: a Region XOR mask removes all input capture.
//
// Destroyed on fullscreen (Loader deactivates → release() → cava stops) so
// cava doesn't consume CPU during gaming or fullscreen video.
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

            // Inset so the wave doesn't leak behind the connected-mode frame ring.
            readonly property real frameInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0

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
            // XOR mask vs transparent rect → empty input region, fully click-through.
            mask: Region {
                item: maskRect
                intersection: Intersection.Xor
            }

            Component.onCompleted: MatusCavaService.retain()
            Component.onDestruction: MatusCavaService.release()

            // --- Visual Elements ---

            Rectangle {
                id: maskRect

                anchors.fill: parent
                color: "transparent"
            }

            Canvas {
                id: canvas

                // Visual amplitude cap — wave occupies at most 80% of the visible height.
                readonly property real amplitudeScale: 0.8

                // Draws a filled smooth wave: quadraticCurveTo through bar midpoints. isShadow = translucent offset pass.
                function drawMountainWave(ctx, data, isShadow) {
                    if (data.length < 2)
                        return;

                    const inset = vis.frameInset;
                    const drawWidth = width - 2 * inset;
                    const visibleHeight = height - inset;
                    const drawHeight = visibleHeight * amplitudeScale;
                    const baseY = visibleHeight;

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
                        const grad = ctx.createLinearGradient(0, baseY - drawHeight, 0, baseY);
                        grad.addColorStop(0, Theming.withAlpha(Theming.inversePrimary, 0.7));
                        grad.addColorStop(1, Theming.withAlpha(Theming.primary, 0.7));
                        ctx.fillStyle = grad;
                    }

                    ctx.moveTo(inset, baseY);
                    ctx.lineTo(inset, baseY - data[0] * drawHeight);

                    var barWidth = drawWidth / (data.length - 1);
                    for (let i = 0; i < data.length - 1; i++) {
                        const xCurr = inset + i * barWidth;
                        const yCurr = baseY - data[i] * drawHeight;
                        const xNext = inset + (i + 1) * barWidth;
                        const yNext = baseY - data[i + 1] * drawHeight;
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
                    const ctx = getContext("2d");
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

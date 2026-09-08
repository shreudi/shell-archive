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

            // Palette from the configured theme role
            // main fills bars / gradient bottom, alt tops the wave gradient.
            readonly property var palette: {
                switch (MatusConfig.visualizerColor) {
                case "secondary":
                    return {
                        "main": Theming.secondary,
                        "alt": Theming.primary
                    };
                case "tertiary":
                    return {
                        "main": Theming.tertiary,
                        "alt": Theming.secondary
                    };
                case "warm":
                    return {
                        "main": Theming.error,
                        "alt": Theming.tertiary
                    };
                case "deep":
                    return {
                        "main": Theming.primaryContainer,
                        "alt": Theming.primary
                    };
                default:
                    return {
                        "main": Theming.primary,
                        "alt": Theming.inversePrimary
                    };
                }
            }

            readonly property bool barsMode: MatusConfig.visualizerStyle === "bars"

            screen: loader.modelData
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "matushell:visualizer"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            implicitHeight: 200
            anchors {
                left: true
                right: true
                bottom: true
            }

            // fully click-through.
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

                // Draws a filled smooth wave, a quadraticCurveTo through bar midpoints. isShadow = translucent offset pass.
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
                        ctx.fillStyle = vis.palette.main;
                    } else {
                        ctx.globalAlpha = 1.0;
                        // Vertical gradient: alt role at top → main role at bottom,
                        // both at 0.7 alpha. Colors follow the configured palette.
                        const grad = ctx.createLinearGradient(0, baseY - drawHeight, 0, baseY);
                        grad.addColorStop(0, Theming.withAlpha(vis.palette.alt, 0.7));
                        grad.addColorStop(1, Theming.withAlpha(vis.palette.main, 0.7));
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

                // Draws Bar mode frequency pills. Color mixes from
                // the muted alt role at the base to main at the peaks by intensity.
                function drawBars(ctx, data) {
                    if (data.length < 1)
                        return;

                    const inset = vis.frameInset;
                    const drawWidth = width - 2 * inset;
                    const visibleHeight = height - inset;
                    const drawHeight = visibleHeight * amplitudeScale;
                    const baseY = visibleHeight;
                    const slot = drawWidth / data.length;
                    const barWidth = slot * 0.5;
                    const capRadius = barWidth / 2;

                    ctx.globalAlpha = 1.0;

                    for (let i = 0; i < data.length; i++) {
                        const barHeight = Math.max(barWidth, data[i] * drawHeight);
                        const x = inset + i * slot + (slot - barWidth) / 2;
                        const y = baseY - barHeight;
                        const intensity = Math.min(1, barHeight / drawHeight);
                        ctx.fillStyle = Theming.mix(vis.palette.alt, vis.palette.main, intensity);

                        // Rect body + semicircular cap on top.
                        ctx.beginPath();
                        ctx.moveTo(x, baseY);
                        ctx.lineTo(x, y + capRadius);
                        ctx.arc(x + capRadius, y + capRadius, capRadius, Math.PI, 2 * Math.PI);
                        ctx.lineTo(x + barWidth, baseY);
                        ctx.closePath();
                        ctx.fill();
                    }
                }

                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const data = MatusCavaService.cavaData;
                    if (vis.barsMode) {
                        drawBars(ctx, data);
                    } else {
                        drawMountainWave(ctx, data, true);
                        drawMountainWave(ctx, data, false);
                    }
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

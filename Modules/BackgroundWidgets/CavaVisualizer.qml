pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services

// Per-screen audio frequency mountain-wave visualizer.
// Sits at WlrLayer.Bottom — above the wallpaper (Background layer) but below
// all application windows and the rest of the shell (Top/Overlay layers).
// Fully click-through: a Region XOR mask removes all input capture.
Variants {
    id: root

    model: Quickshell.screens

    // ---

    PanelWindow {
        id: vis

        required property var modelData

        screen: modelData
        // Bottom layer: above WlrLayer.Background (wallpaper), below everything else.
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "matushell:visualizer"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        // Ignore exclusive zones — don't push application windows up.
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        // Height is a fixed visual band. Not a UI element, so no token scaling.
        // In connected mode extend by screenFrameThickness so the wave fills
        // behind the frame ring all the way to the physical screen edge.
        implicitHeight: 200 + (MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0)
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

            // Visual amplitude cap — wave occupies at most 60% of the band height.
            readonly property real _amplitudeScale: 0.8

            // Draws a filled smooth wave silhouette from frequency bar data.
            // Uses quadraticCurveTo through bar midpoints for organic smoothing.
            // isShadow=true: translucent offset pass; isShadow=false: gradient pass.
            function drawMountainWave(ctx, data, isShadow) {
                if (data.length < 2)
                    return;

                ctx.beginPath();

                var drawHeight = height * _amplitudeScale;
                var baseY = height;

                if (isShadow) {
                    ctx.globalAlpha = 0.15;
                    ctx.save();
                    ctx.translate(0, -6);
                    ctx.scale(1.01, 1.02);
                } else {
                    ctx.globalAlpha = 1.0;
                    // Vertical gradient: primary at top → inversePrimary at bottom,
                    // both at 0.7 alpha. Matches Caelestia's tamed palette.
                    var grad = ctx.createLinearGradient(0, 0, 0, baseY);
                    grad.addColorStop(0, Theming.withAlpha(Theming.inversePrimary, 0.7));
                    grad.addColorStop(1, Theming.withAlpha(Theming.primary, 0.7));
                    ctx.fillStyle = grad;
                }

                ctx.moveTo(0, baseY);
                ctx.lineTo(0, baseY - data[0] * drawHeight);

                var barWidth = width / (data.length - 1);
                for (var i = 0; i < data.length - 1; i++) {
                    var xCurr = i * barWidth;
                    var yCurr = baseY - data[i] * drawHeight;
                    var xNext = (i + 1) * barWidth;
                    var yNext = baseY - data[i + 1] * drawHeight;
                    ctx.quadraticCurveTo(xCurr, yCurr, (xCurr + xNext) / 2, (yCurr + yNext) / 2);
                }

                ctx.lineTo((data.length - 1) * barWidth, baseY - data[data.length - 1] * drawHeight);
                ctx.lineTo(width, baseY);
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

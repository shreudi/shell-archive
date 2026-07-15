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

            // Draws a filled smooth wave silhouette from frequency bar data.
            // Uses quadraticCurveTo through bar midpoints for organic smoothing.
            // isShadow=true: translucent offset pass; isShadow=false: solid pass.
            function drawMountainWave(ctx, data, isShadow) {
                if (data.length < 2)
                    return;

                ctx.beginPath();

                if (isShadow) {
                    ctx.globalAlpha = 0.3;
                    ctx.save();
                    // Shift the shadow slightly upward and scale it a touch larger
                    // so it peeks behind the solid wave on both sides.
                    ctx.translate(0, -10);
                    ctx.scale(1.02, 1.05);
                } else {
                    ctx.globalAlpha = 1.0;
                }

                // Single solid color from the active M3 palette.
                ctx.fillStyle = Theming.primary;
                ctx.moveTo(0, height);
                ctx.lineTo(0, height - data[0] * height);

                var barWidth = width / (data.length - 1);
                for (var i = 0; i < data.length - 1; i++) {
                    var xCurr = i * barWidth;
                    var yCurr = height - data[i] * height;
                    var xNext = (i + 1) * barWidth;
                    var yNext = height - data[i + 1] * height;
                    // Control point at current bar, target at midpoint between
                    // current and next — produces a smooth curve without overshoot.
                    ctx.quadraticCurveTo(xCurr, yCurr, (xCurr + xNext) / 2, (yCurr + yNext) / 2);
                }

                // Final segment to the last bar, then close down to the bottom edge.
                ctx.lineTo((data.length - 1) * barWidth, height - data[data.length - 1] * height);
                ctx.lineTo(width, height);
                ctx.closePath();
                ctx.fill();

                if (isShadow)
                    ctx.restore();
            }

            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                // Shadow pass — semi-transparent, slightly offset and scaled up,
                // adds visual depth behind the main wave.
                drawMountainWave(ctx, MatusCavaService.cavaData, true);
                // Solid pass — the primary wave in Theming.primary.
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

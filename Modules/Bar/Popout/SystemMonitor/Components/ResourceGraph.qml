pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Sparkline of a rolling usage history: antialiased polyline over a faint
// area fill. Canvas 2D, single paint pass per sample batch — repaints only
// when the history array instance is replaced.
//
// RETIRED from the system monitor popout: the metric-selection sparkline was
// replaced by NetworkGraph when the bottom row became a live network graph.
// Kept for future reuse — feed it a 0..maxValue history array (e.g.
// MatusResourceService cpuHistory or MatusGpuService gpuUsageHistory) plus
// line/fill colors.
Canvas {
    id: root

    // --- Public API ---
    property var history: []
    property real maxValue: 100
    property color lineColor: Theming.primary
    property color fillColor: Theming.primary

    // --- Geometry ---
    readonly property real lineWidth: Math.max(1, Math.round(2 * Theming.paddingMultiplier))

    onHistoryChanged: requestPaint()
    onLineColorChanged: requestPaint()
    onFillColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        var samples = root.history;
        if (!samples || samples.length < 2)
            return;

        // Inset the plot by half a stroke so round caps never clip at edges.
        var inset = root.lineWidth / 2;
        var plotHeight = height - root.lineWidth;
        var step = width / (samples.length - 1);

        ctx.beginPath();
        ctx.strokeStyle = String(root.lineColor);
        ctx.lineWidth = root.lineWidth;
        ctx.lineJoin = "round";
        ctx.lineCap = "round";

        for (var i = 0; i < samples.length; i++) {
            var v = Math.max(0, Math.min(maxValue, samples[i]));
            var y = inset + plotHeight - (v / maxValue) * plotHeight;
            if (i === 0)
                ctx.moveTo(0, y);
            else
                ctx.lineTo(i * step, y);
        }

        ctx.stroke();

        // Close the area fill down to the baseline.
        ctx.lineTo(width, inset + plotHeight);
        ctx.lineTo(0, inset + plotHeight);
        ctx.closePath();
        ctx.globalAlpha = 0.12;
        ctx.fillStyle = String(root.fillColor);
        ctx.fill();
        ctx.globalAlpha = 1.0;
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Dual-series network sparkline, ported from caelestia's C++ SparklineItem
// (plugin/src/Caelestia/Internal/sparklineitem.cpp) to a QML Canvas: upload
// line behind, download line in front, each with a translucent area fill.
// The host drives `slideProgress` with a linear one-interval animation
// restarted on every history push, scrolling the polyline left by exactly one
// sample step per tick; histories hold one extra sample so the outgoing point
// slides fully off-canvas before being dropped.
Canvas {
    id: root

    // --- Public API ---
    property var upHistory: []
    property var downHistory: []
    property int historyLength: 60
    property real maxValue: 1024
    property real slideProgress: 0
    property color upColor: Theming.secondary
    property color downColor: Theming.tertiary
    property real upFillAlpha: 0.15
    property real downFillAlpha: 0.2

    // --- Geometry ---
    readonly property real lineWidth: Math.max(1, Math.round(2 * Theming.paddingMultiplier))

    // One right-anchored polyline: partial histories grow leftward from the
    // right edge; full ones scroll with slideProgress. The area fill closes
    // down to the baseline.
    function drawSeries(ctx, samples, color, fillAlpha) {
        if (!samples || samples.length < 2 || root.maxValue <= 0)
            return;

        // Inset by half a stroke so round caps never clip at the edges.
        var inset = root.lineWidth / 2;
        var plotHeight = height - root.lineWidth;
        var stepX = width / (root.historyLength - 1);
        var len = samples.length;
        var startX = width - (len - 1) * stepX - stepX * root.slideProgress + stepX;

        ctx.beginPath();
        for (var i = 0; i < len; i++) {
            var y = inset + plotHeight - Math.min(samples[i], root.maxValue) / root.maxValue * plotHeight;
            if (i === 0)
                ctx.moveTo(startX, y);
            else
                ctx.lineTo(startX + i * stepX, y);
        }

        ctx.strokeStyle = String(color);
        ctx.lineWidth = root.lineWidth;
        ctx.lineJoin = "round";
        ctx.lineCap = "round";
        ctx.stroke();

        ctx.lineTo(startX + (len - 1) * stepX, inset + plotHeight);
        ctx.lineTo(startX, inset + plotHeight);
        ctx.closePath();
        ctx.globalAlpha = fillAlpha;
        ctx.fillStyle = String(color);
        ctx.fill();
        ctx.globalAlpha = 1.0;
    }

    onPaint: {
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        drawSeries(ctx, root.upHistory, root.upColor, root.upFillAlpha);
        drawSeries(ctx, root.downHistory, root.downColor, root.downFillAlpha);
    }

    onUpHistoryChanged: requestPaint()
    onDownHistoryChanged: requestPaint()
    onMaxValueChanged: requestPaint()
    onSlideProgressChanged: requestPaint()
    onUpColorChanged: requestPaint()
    onDownColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
}

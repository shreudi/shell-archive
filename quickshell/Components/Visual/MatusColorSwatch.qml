pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// 3-segment color swatch circle — top = first color, bottom-left = second,
// bottom-right = third. Two colors render as top/bottom halves. Falls back to
// a full circle of the first color while the trio is incomplete; paints
// nothing while empty.
Canvas {
    id: root

    // --- Public API ---
    property var colors: []

    width: 56 * Theming.paddingMultiplier
    height: width
    antialiasing: true

    onColorsChanged: root.requestPaint()
    onWidthChanged: root.requestPaint()
    onHeightChanged: root.requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        var cx = width / 2, cy = height / 2, r = width / 2
        ctx.clearRect(0, 0, width, height)
        if (root.colors.length === 0)
            return
        if (root.colors.length === 2) {
            // Two-tone palette — top half first color, bottom half second.
            ctx.beginPath()
            ctx.moveTo(cx, cy)
            ctx.arc(cx, cy, r, Math.PI, 2 * Math.PI)
            ctx.closePath()
            ctx.fillStyle = root.colors[0]
            ctx.fill()
            ctx.beginPath()
            ctx.moveTo(cx, cy)
            ctx.arc(cx, cy, r, 0, Math.PI)
            ctx.closePath()
            ctx.fillStyle = root.colors[1]
            ctx.fill()
            return
        }
        if (root.colors.length < 3) {
            // Trio still generating — full circle of the first color.
            ctx.beginPath()
            ctx.arc(cx, cy, r, 0, 2 * Math.PI)
            ctx.closePath()
            ctx.fillStyle = root.colors[0]
            ctx.fill()
            return
        }
        // Top half: first color
        ctx.beginPath()
        ctx.moveTo(cx, cy)
        ctx.arc(cx, cy, r, Math.PI, 2 * Math.PI)
        ctx.closePath()
        ctx.fillStyle = root.colors[0]
        ctx.fill()
        // Bottom-left: second color
        ctx.beginPath()
        ctx.moveTo(cx, cy)
        ctx.arc(cx, cy, r, Math.PI, Math.PI * 0.5, true)
        ctx.closePath()
        ctx.fillStyle = root.colors[1]
        ctx.fill()
        // Bottom-right: third color
        ctx.beginPath()
        ctx.moveTo(cx, cy)
        ctx.arc(cx, cy, r, Math.PI * 0.5, 2 * Math.PI, true)
        ctx.closePath()
        ctx.fillStyle = root.colors[2]
        ctx.fill()
    }
}

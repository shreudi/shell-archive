// Pure edit-mode math — trimmed port of ii-p3drovfx edit_mode.js adapted to
// Matushell's single-desktop scope (no tabs/lockscreen/bar-drag machinery).
// All functions are pure; callers pass screen/config values in.
.pragma library

var undoLimit = 50
var minCardScale = 0.35
var maxCardScale = 0.86
var sizeSteps = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]

// Shrunken card rect: the desktop scaled to fit beside the floating drawer (right)
// and toolbar band (top), centered horizontally when closed and shifted left when open.
// input: { screenWidth, screenHeight, insetTop, insetBottom, insetLeft, insetRight,
//          toolbarBand, drawerWidth, drawerGap, margin }
function viewportGeometry(input) {
    var drawerGap = input.drawerGap !== undefined ? input.drawerGap : 16
    var availW = input.screenWidth - input.insetLeft - input.insetRight - input.drawerWidth - drawerGap - 2 * input.margin
    var availH = input.screenHeight - input.insetTop - input.insetBottom - input.toolbarBand - 2 * input.margin
    if (availW < 50)
        availW = 50
    if (availH < 50)
        availH = 50

    var scale = Math.min(1.0, availW / input.screenWidth, availH / input.screenHeight)
    scale = Math.max(minCardScale, Math.min(maxCardScale, scale))

    var width = Math.round(input.screenWidth * scale)
    var height = Math.round(input.screenHeight * scale)

    var topBound = input.insetTop + input.toolbarBand + input.margin
    var bottomBound = input.screenHeight - input.insetBottom - input.margin
    var y = Math.round(topBound + Math.max(0, (bottomBound - topBound - height) / 2))

    var usableLeft = input.insetLeft + input.margin
    var usableRight = input.screenWidth - input.insetRight - input.margin
    var usableW = Math.max(0, usableRight - usableLeft)
    var centerX = Math.round(usableLeft + Math.max(0, (usableW - width) / 2))
    var shiftedX = Math.round(usableLeft + Math.max(0, (usableW - (width + drawerGap + input.drawerWidth)) / 2))
    var drawerX = shiftedX + width + drawerGap
    var drawerY = y
    var drawerHeight = height

    return {
        scale: scale,
        x: centerX,
        centerX: centerX,
        shiftedX: shiftedX,
        y: y,
        width: width,
        height: height,
        drawerWidth: input.drawerWidth,
        drawerGap: drawerGap,
        drawerX: drawerX,
        drawerY: drawerY,
        drawerHeight: drawerHeight,
        toolbarBand: input.toolbarBand
    }
}

function cardX(geometry, drawerT) {
    var d = drawerT !== undefined ? drawerT : 0
    return geometry.centerX + (geometry.shiftedX - geometry.centerX) * d
}

// Animated transform of the fullscreen canvas at progress t (0..1) and drawerT (0..1):
// interpolates from identity to the centered/shifted card placement.
function atProgress(geometry, t, drawerT) {
    var targetX = cardX(geometry, drawerT)
    return {
        scale: 1.0 + (geometry.scale - 1.0) * t,
        x: targetX * t,
        y: geometry.y * t
    }
}

// Screen point -> widget-canvas point at progress t and drawerT (both windows are
// fullscreen-aligned so screen coords match the chrome window's).
function canvasPointFromScreen(geometry, t, sx, sy, drawerT) {
    var transform = atProgress(geometry, t, drawerT)
    if (transform.scale <= 0.001)
        return {
            x: 0,
            y: 0
        }
    return {
        x: (sx - transform.x) / transform.scale,
        y: (sy - transform.y) / transform.scale
    }
}

// Local slice of the left-to-right edit-mode sweep for an item at centreX.
function revealAt(reveal, centreX, spanW, band) {
    if (reveal <= 0)
        return 0
    if (spanW <= 0)
        return Math.min(1, reveal)
    var b = band !== undefined ? band : 0.45
    var nx = centreX / spanW
    if (reveal >= 1 && nx <= 1)
        return 1
    return Math.max(0, Math.min(1, (reveal * (1 + b) - nx) / b))
}

function steppedScale(current, dir) {
    var best = null
    for (var i = 0; i < sizeSteps.length; i++) {
        if (dir > 0 && sizeSteps[i] > current + 0.001 && (best === null || sizeSteps[i] < best))
            best = sizeSteps[i]
        if (dir < 0 && sizeSteps[i] < current - 0.001 && (best === null || sizeSteps[i] > best))
            best = sizeSteps[i]
    }
    return best
}

function nearestSizeStep(current) {
    var best = sizeSteps[0]
    for (var i = 1; i < sizeSteps.length; i++) {
        if (Math.abs(sizeSteps[i] - current) < Math.abs(best - current))
            best = sizeSteps[i]
    }
    return best
}

// History stacks are reassigned, never mutated (property change notifications).
function undoPush(stack, entry) {
    var next = stack.slice()
    next.push(entry)
    if (next.length > undoLimit)
        next.shift()
    return next
}

function undoPop(stack) {
    if (stack.length === 0)
        return {
            stack: stack,
            entry: null
        }
    var next = stack.slice()
    return {
        stack: next,
        entry: next.pop()
    }
}

// Escape precedence ladder: first match wins.
// state: { widgetMenuOpen, drawerOpen, selectionActive }
// Panel anchor beside a widget rect: right of widgets on the left screen half,
// left of widgets on the right half; clamped into the window.
function anchorBeside(rect, panelW, panelH, winW, winH) {
    var gap = 8
    var x = rect.x + rect.width / 2 <= winW / 2 ? rect.x + rect.width + gap : rect.x - panelW - gap
    x = Math.min(Math.max(x, gap), Math.max(gap, winW - panelW - gap))
    var y = Math.min(Math.max(rect.y, gap), Math.max(gap, winH - panelH - gap))
    return {
        x: Math.round(x),
        y: Math.round(y)
    }
}

function resolveEscape(state) {
    if (state.widgetMenuOpen)
        return "closeWidgetMenu"
    if (state.drawerOpen)
        return "closeDrawer"
    if (state.selectionActive)
        return "clearSelection"
    return "exit"
}

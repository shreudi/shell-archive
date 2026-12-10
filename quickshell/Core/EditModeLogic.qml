pragma Singleton

import "EditModeMath.js" as EditModeMath
import QtQuick
import Quickshell

// Forwards the pure EditModeMath.js helpers as a stable QML-facing API.
Singleton {
    id: root

    function viewportGeometry(input) {
        return EditModeMath.viewportGeometry(input)
    }

    function cardX(geometry, drawerT) {
        return EditModeMath.cardX(geometry, drawerT)
    }

    function atProgress(geometry, t, drawerT) {
        return EditModeMath.atProgress(geometry, t, drawerT)
    }

    function canvasPointFromScreen(geometry, t, sx, sy, drawerT) {
        return EditModeMath.canvasPointFromScreen(geometry, t, sx, sy, drawerT)
    }

    function revealAt(reveal, centreX, spanW, band) {
        return EditModeMath.revealAt(reveal, centreX, spanW, band)
    }

    function steppedScale(current, dir) {
        return EditModeMath.steppedScale(current, dir)
    }

    function anchorBeside(rect, panelW, panelH, winW, winH) {
        return EditModeMath.anchorBeside(rect, panelW, panelH, winW, winH)
    }

    function undoPush(stack, entry) {
        return EditModeMath.undoPush(stack, entry)
    }

    function undoPop(stack) {
        return EditModeMath.undoPop(stack)
    }

    function resolveEscape(state) {
        return EditModeMath.resolveEscape(state)
    }
}

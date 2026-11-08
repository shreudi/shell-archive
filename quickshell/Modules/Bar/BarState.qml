pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Reveal state owner for the status bar. Publishes visibility for the bar
// and the island plus their progress drivers, orientation offsets, and
// hide-distance translates. Bindings reference scalar inputs only;
// BarContent stays the layout tree and sets the reveal bools.
Item {
    id: root

    // --- Public API ---
    enum Visibility {
        Hidden,
        Revealing,
        Visible,
        Parked
    }

    property bool barReveal: true
    property bool islandReveal: true
    property real thickness: 0
    property real edgePadStart: 0
    property real edgePadEnd: 0
    property real islandFarEdge: 0
    property bool isBottom: false
    property bool isVertical: false
    property bool isRightBar: false
    property bool isIslandPill: false
    property bool isIslandActive: false

    // --- Animation State ---
    property real revealProgress: barReveal ? 1 : 0
    property real islandRevealProgress: islandReveal ? 1 : 0
    property real orientationOffsetX: 0
    property real orientationOffsetY: 0

    // --- Derived translates ---
    readonly property real revealTranslateY: (1 - Math.min(1, revealProgress)) * (isBottom ? 1 : -1) * (thickness + (isBottom ? edgePadEnd : edgePadStart) + Math.round(10 * Theming.paddingMultiplier))
    readonly property real revealTranslateX: isVertical ? ((1 - Math.min(1, revealProgress)) * (isRightBar ? 1 : -1) * (thickness + (isRightBar ? edgePadEnd : edgePadStart) + Math.round(10 * Theming.paddingMultiplier))) : 0
    // Island hide distance is its far edge plus overshoot: a lowered island
    // must travel far enough to fully leave the screen even when shorter
    // than the bar row.
    readonly property real islandRevealTranslateY: (isVertical && isIslandActive) ? ((1 - Math.min(1, islandRevealProgress)) * (isBottom ? 1 : -1) * (islandFarEdge + Math.round(10 * Theming.paddingMultiplier))) : (isIslandPill ? ((1 - Math.min(1, revealProgress)) * (isBottom ? 1 : -1) * (islandFarEdge + Math.round(10 * Theming.paddingMultiplier))) : revealTranslateY)

    readonly property int barVisibility: barReveal ? BarState.Visibility.Visible : (MatusOverlays.pendingBarReveals > 0 ? BarState.Visibility.Parked : BarState.Visibility.Hidden)
    readonly property int islandVisibility: islandReveal ? BarState.Visibility.Visible : BarState.Visibility.Hidden

    // --- Child Objects ---
    Behavior on revealProgress {
        enabled: MatusOverlays.shellReady

        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    Behavior on islandRevealProgress {
        enabled: MatusOverlays.shellReady

        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }
}

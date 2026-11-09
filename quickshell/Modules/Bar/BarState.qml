pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Reveal state owner for the status bar. Publishes visibility for the bar
// and the island plus their progress drivers, orientation offsets, and
// hide-distance translates. The bar/island hide decision lives here; the
// layout tree feeds it scalar hover and monitor inputs only.
Item {
    id: root

    // --- Public API ---
    enum Visibility {
        Hidden,
        Revealing,
        Visible,
        Parked
    }

    // --- Reveal Inputs ---
    // Mirrors BarGeometry values: 0 = Horizontal, 1 = Vertical / Start, 1 = End.
    property int orientation: 0
    property int edge: 0
    property bool effectiveAutoHide: false
    property bool islandEffectiveAutoHide: false
    property bool hoverZoneActive: false
    property bool topHovered: false
    property bool contentHovered: false
    property bool bottomHovered: false
    property bool islandBridgeHovered: false
    property bool islandHovered: false
    property bool islandTopHovered: false
    property bool islandExpanded: false
    property var dynamicIsland: null
    property real thickness: 0
    property real edgePadStart: 0
    property real edgePadEnd: 0
    property real islandFarEdge: 0
    property bool isIslandPill: false
    property bool isIslandActive: false
    // --- Reveal State ---
    // Vertical top-centered island/dashboard never pull the side bar in;
    // parked side popouts (pendingBarReveals) still force it (bar-popouts §4).
    readonly property bool barReveal: !MatusLockService.locked && !MatusLockService.lockPending && (!effectiveAutoHide || (hoverZoneActive && (topHovered || contentHovered || bottomHovered || islandBridgeHovered || (orientation !== 1 && islandHovered))) || (MatusOverlays.activePopups > 0 && !(orientation === 1 && MatusOverlays.activeOverlay && (MatusOverlays.activeOverlay === dynamicIsland || MatusOverlays.activeOverlay.isEdgeAnchored === true) && MatusOverlays.pendingBarReveals === 0)) || (orientation !== 1 && isIslandActive && MatusConfig.bar.island.osd && (MatusOsdModel.progressActive || MatusOsdModel.textActive)) || (orientation !== 1 && isIslandActive && MatusConfig.bar.island.notificationsPopup && MatusNotificationService.popups.length > 0))
    // Vertical pill island hides like the dock: its own top-edge trigger,
    // independent of the side bar hover zones.
    readonly property bool islandReveal: (orientation !== 1 || !isIslandActive) ? barReveal : (!MatusLockService.locked && !MatusLockService.lockPending && (!islandEffectiveAutoHide || islandTopHovered || (dynamicIsland && dynamicIsland.isHovered) || islandExpanded || (isIslandActive && MatusConfig.bar.island.osd && (MatusOsdModel.progressActive || MatusOsdModel.textActive)) || (isIslandActive && MatusConfig.bar.island.notificationsPopup && MatusNotificationService.popups.length > 0)))

    // --- Animation State ---
    property real revealProgress: barReveal ? 1 : 0
    property real islandRevealProgress: islandReveal ? 1 : 0
    property real orientationOffsetX: 0
    property real orientationOffsetY: 0

    // --- Derived translates ---
    readonly property real revealTranslateY: (1 - Math.min(1, revealProgress)) * ((orientation === 0 && edge === 1) ? 1 : -1) * (thickness + ((orientation === 0 && edge === 1) ? edgePadEnd : edgePadStart) + Math.round(10 * Theming.paddingMultiplier))
    readonly property real revealTranslateX: orientation === 1 ? ((1 - Math.min(1, revealProgress)) * ((edge === 1) ? 1 : -1) * (thickness + ((edge === 1) ? edgePadEnd : edgePadStart) + Math.round(10 * Theming.paddingMultiplier))) : 0
    // Island hide distance is its far edge plus overshoot: a lowered island
    // must travel far enough to fully leave the screen even when shorter
    // than the bar row. The vertical island is top-centered, so it always
    // exits upward (-1) regardless of side edge.
    readonly property real islandRevealTranslateY: (orientation === 1 && isIslandActive) ? ((1 - Math.min(1, islandRevealProgress)) * -1 * (islandFarEdge + Math.round(10 * Theming.paddingMultiplier))) : (isIslandPill ? ((1 - Math.min(1, revealProgress)) * ((orientation === 0 && edge === 1) ? 1 : -1) * (islandFarEdge + Math.round(10 * Theming.paddingMultiplier))) : revealTranslateY)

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

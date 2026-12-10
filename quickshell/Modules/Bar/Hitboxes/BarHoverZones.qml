pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Modules.Bar

// Edge hover zones: top/bottom triggers, the floating-island bridge, and
// the vertical island/dashboard top strips. All zones are adjacent (never
// overlapping the widgets below); sizes are projected through BarGeometry.
// BarState reads the hovered flags; ShellMask reads the hitboxes.
Item {
    id: root

    // --- Public API ---
    property var geometry: null
    property var state: null
    property var contentArea: null
    property var dynamicIsland: null

    property alias topHitbox: topHoverArea
    property alias bottomHitbox: bottomHoverArea
    property alias dynamicIslandBridgeHitbox: dynamicIslandHoverBridge
    property alias dynamicIslandEdgeHitbox: dynamicIslandEdgeHoverArea
    property alias dashboardTopHitbox: dashboardTopHoverArea

    // Mask items consumed by ShellMask: null while the zone is inactive, so
    // the active-time predicates live here beside the state they read.
    readonly property Item topMaskItem: root.state.hoverZoneActive && MatusOverlays.activePopups === 0 ? topHoverArea : null
    readonly property Item bottomMaskItem: root.state.hoverZoneActive && root.state.barReveal && MatusOverlays.activePopups === 0 ? bottomHoverArea : null
    readonly property Item dynamicIslandBridgeMaskItem: root.state.hoverZoneActive && root.state.barReveal && MatusOverlays.activePopups === 0 && !root.geometry.isVertical ? dynamicIslandHoverBridge : null
    readonly property Item dynamicIslandEdgeMaskItem: root.state.dynamicIslandHoverZoneActive && root.geometry.isVertical && root.geometry.isDynamicIslandActive && MatusOverlays.activePopups === 0 ? dynamicIslandEdgeHoverArea : null
    readonly property Item dashboardTopMaskItem: root.geometry.isVertical && !root.geometry.isDynamicIslandActive && !root.state.fullscreen && !MatusLockService.locked && !MatusLockService.lockPending && !MatusEditMode.presented && MatusOverlays.activePopups === 0 ? dashboardTopHoverArea : null

    readonly property bool topHovered: topHoverZone.hovered
    readonly property bool bottomHovered: bottomHoverZone.hovered
    readonly property bool dynamicIslandBridgeHovered: dynamicIslandBridgeHoverZone.hovered
    readonly property bool dynamicIslandTopHovered: dynamicIslandTopHoverZone.hovered
    readonly property bool dashboardTopHovered: dashboardTopHoverZone.hovered
    // 879 is the DashHome width proxy this centered top strip must match.
    readonly property real topEdgeHoverWidth: Math.round(879 * Theming.paddingMultiplier)

    anchors.fill: parent

    // Publish the dashboard hover flag to BarState, which owns the overlay toggle.
    Binding {
        target: root.state
        property: "dashboardTopHovered"
        value: root.dashboardTopHovered
    }

    // Edge hover zone — triggers bar reveal when auto-hide is active.
    // Projected in along/across space and sized to stop exactly where
    // contentArea starts, so hover never overlaps widgets below (§10).
    Item {
        id: topHoverArea

        // Vertical: the top strip belongs to the top-centered island/dashboard;
        // start below it (adjacent, never overlapping) so top-edge hover never
        // reveals the side bar. The across gap bridges pad only when revealed,
        // so a hidden bar's thin edge strip is not an accidental trigger.
        readonly property real topStripHeight: root.geometry.isDynamicIslandActive ? dynamicIslandEdgeHoverArea.height : dashboardTopHoverArea.height
        readonly property real edgeGap: (root.geometry.mergedWithFrame ? 0 : root.geometry.frameInset) + (root.state.barReveal ? (root.geometry.edge === BarGeometry.Edge.Start ? root.geometry.padStart : root.geometry.padEnd) : 0) + Math.floor(Theming.barPadding / 2)
        readonly property real alongPos: root.geometry.isVertical ? topStripHeight : 0
        readonly property real alongSize: root.geometry.isVertical ? (root.geometry.windowHeight - alongPos) : root.geometry.windowWidth
        readonly property real acrossPos: root.geometry.edge === BarGeometry.Edge.Start ? 0 : ((root.geometry.isVertical ? root.geometry.windowWidth : root.geometry.windowHeight) - edgeGap)
        readonly property var hoverRect: root.geometry.project({
            alongPos: alongPos,
            acrossPos: acrossPos,
            alongSize: alongSize,
            acrossSize: edgeGap
        })

        visible: root.state.hoverZoneActive
        z: 9999
        x: hoverRect.x
        y: hoverRect.y
        width: hoverRect.width
        height: hoverRect.height

        HoverHandler {
            id: topHoverZone
        }
    }

    // Buffer zone — prevents bar from collapsing if cursor drifts off bar buttons.
    // Projected in along/across space, adjacent to contentArea on the far side.
    Item {
        id: bottomHoverArea

        readonly property real contentAcrossPos: root.geometry.isVertical ? root.contentArea.x : root.contentArea.y
        readonly property real contentAcrossSize: root.geometry.isVertical ? root.contentArea.width : root.contentArea.height
        readonly property real bufferAcrossPos: root.geometry.edge === BarGeometry.Edge.Start ? contentAcrossPos + contentAcrossSize : contentAcrossPos - Theming.barHeight
        readonly property var bufferRect: root.geometry.project({
            alongPos: 0,
            acrossPos: bufferAcrossPos,
            alongSize: root.geometry.isVertical ? root.geometry.windowHeight : root.geometry.windowWidth,
            acrossSize: Theming.barHeight
        })

        visible: root.state.hoverZoneActive && root.state.barReveal
        z: 9999
        x: bufferRect.x
        y: bufferRect.y
        width: bufferRect.width
        height: bufferRect.height

        HoverHandler {
            id: bottomHoverZone
        }
    }

    // Hover bridge between the bar row and a floating island pushed away by
    // its edge margin: starts where bottomHoverArea ends (barHeight past the
    // bar row) and ends flush at the island edge — adjacent, zero overlap —
    // so auto-hide reveal survives the cursor travelling the gap.
    // Horizontal only; projected with across from the island and content edges.
    Item {
        id: dynamicIslandHoverBridge

        readonly property real dynamicIslandTopAbs: root.geometry.edge === BarGeometry.Edge.Start ? (root.geometry.dynamicIslandPad + Math.floor(Theming.barPadding / 2) + Math.round((Theming.barHeight - Theming.islandHeight) / 2)) : (root.geometry.windowHeight - (root.geometry.dynamicIslandPad + Math.floor(Theming.barPadding / 2) + Math.round((Theming.barHeight - Theming.islandHeight) / 2) + Theming.islandHeight))
        readonly property real dynamicIslandBottomAbs: root.geometry.edge === BarGeometry.Edge.Start ? (dynamicIslandTopAbs + Theming.islandHeight) : (root.geometry.windowHeight - (root.geometry.dynamicIslandPad + Math.floor(Theming.barPadding / 2) + Math.round((Theming.barHeight - Theming.islandHeight) / 2)))
        readonly property real bridgeAcrossPos: root.geometry.edge === BarGeometry.Edge.Start ? (root.contentArea.y + root.contentArea.height + Theming.barHeight) : dynamicIslandBottomAbs
        readonly property real bridgeAcrossSize: root.geometry.edge === BarGeometry.Edge.Start ? Math.max(0, dynamicIslandTopAbs - bridgeAcrossPos) : Math.max(0, (root.contentArea.y - Theming.barHeight) - dynamicIslandBottomAbs)
        readonly property var bridgeRect: root.geometry.project({
            alongPos: 0,
            acrossPos: bridgeAcrossPos,
            alongSize: root.geometry.windowWidth,
            acrossSize: bridgeAcrossSize
        })

        visible: root.state.hoverZoneActive && root.state.barReveal && root.geometry.isDynamicIslandPill && !root.geometry.isVertical
        z: 9999
        x: bridgeRect.x
        y: bridgeRect.y
        width: bridgeRect.width
        height: bridgeRect.height

        HoverHandler {
            id: dynamicIslandBridgeHoverZone
        }
    }

    // Top-edge trigger for the vertical island (dock bottomEdgeArea twin).
    // Grows on reveal down to the island bottom (expands, never shrinks, so
    // a stationary cursor stays hovered) — wider forgiveness to stay revealed.
    // Centered DashHome-width strip so the island reveals from the same top
    // area as the dashboard, not from any top hover. Vertical-only: its
    // along axis is down from the top bezel and across is centered.
    Item {
        id: dynamicIslandEdgeHoverArea

        readonly property real stripAlongSize: (root.geometry.mergedWithFrame ? 0 : root.geometry.frameInset) + root.geometry.padAlong + (root.state.dynamicIslandReveal ? (root.dynamicIsland ? root.dynamicIsland.compactHeight : Theming.islandHeight) + Math.round(6 * Theming.paddingMultiplier) : Math.round(6 * Theming.paddingMultiplier))
        readonly property real stripAcrossSize: Math.min(root.geometry.windowWidth, root.topEdgeHoverWidth)
        readonly property var stripRect: root.geometry.project({
            alongPos: 0,
            acrossPos: (root.geometry.windowWidth - stripAcrossSize) / 2,
            alongSize: stripAlongSize,
            acrossSize: stripAcrossSize
        })

        visible: root.state.dynamicIslandHoverZoneActive && root.geometry.isVertical && root.geometry.isDynamicIslandActive
        z: 9999
        x: stripRect.x
        y: stripRect.y
        width: stripRect.width
        height: stripRect.height

        HoverHandler {
            id: dynamicIslandTopHoverZone
        }
    }

    // Non-island vertical twin: hovering the top edge opens the dashboard
    // popout (EdgeAnchoredTop). Open-only on enter; it closes via outside
    // click like any popout, so there is no height flap on leave. Same
    // centered strip as the island trigger, with a static height.
    Item {
        id: dashboardTopHoverArea

        readonly property real stripAlongSize: (root.geometry.mergedWithFrame ? 0 : root.geometry.frameInset) + Math.round(6 * Theming.paddingMultiplier)
        readonly property real stripAcrossSize: Math.min(root.geometry.windowWidth, root.topEdgeHoverWidth)
        readonly property var stripRect: root.geometry.project({
            alongPos: 0,
            acrossPos: (root.geometry.windowWidth - stripAcrossSize) / 2,
            alongSize: stripAlongSize,
            acrossSize: stripAcrossSize
        })

        visible: root.geometry.isVertical && !root.geometry.isDynamicIslandActive && !root.state.fullscreen && !MatusLockService.locked && !MatusLockService.lockPending && !MatusEditMode.presented
        z: 9999
        x: stripRect.x
        y: stripRect.y
        width: stripRect.width
        height: stripRect.height

        HoverHandler {
            id: dashboardTopHoverZone
        }
    }
}

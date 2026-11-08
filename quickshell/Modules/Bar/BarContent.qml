pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Bar.Components
import qs.Modules.Bar.Island
import qs.Modules.Bar.Widgets as BarWidgets // scanner anchor: `as` prevents MediaPlayer type shadowing (IGNORE UNUSED IMPORTS)

// Bar content rendered on matushell:shell for seamless blur with the frame ring.
// Single instance: gated to the primary screen by the Loader in UnifiedShell.
Item {
    id: root

    // --- Public API ---
    property var shellPanel: null
    property var screen: null

    readonly property alias hoverHitbox: topHoverArea
    readonly property alias bottomHoverHitbox: bottomHoverArea
    readonly property alias islandHoverHitbox: islandHoverBridge
    readonly property alias contentHitbox: contentArea
    readonly property alias leftHitbox: leftIslandHitbox
    readonly property alias middleHitbox: middleIslandHitbox
    readonly property alias rightHitbox: rightIslandHitbox
    readonly property alias islandHitbox: dynamicIslandHitbox
    readonly property alias islandEdgeHoverHitbox: islandEdgeHoverArea
    readonly property alias dashboardTopHoverHitbox: dashboardTopHoverArea
    readonly property alias islandOutsideHitbox: islandOutsideClickCatcher
    readonly property alias dynamicIsland: dynamicIslandLoader.item

    // --- Layout & Geometry ---
    // Deprecated aliases: read from geometry. Delete in Phase 7.
    readonly property bool isBottom: geometry.isBottom
    readonly property bool isVertical: geometry.isVertical
    readonly property bool isLeftBar: geometry.isLeftBar
    readonly property bool isRightBar: geometry.isRightBar
    readonly property bool isTransparent: geometry.isTransparent
    readonly property bool isFloat: geometry.isFloat
    readonly property bool isFloatFree: geometry.isFloatFree
    readonly property bool isFloatIsolated: geometry.isFloatIsolated
    readonly property bool isWaterdrop: geometry.isWaterdrop
    readonly property bool isHugging: geometry.isHugging
    readonly property bool isConnectedIsolated: geometry.isConnectedIsolated
    readonly property bool isIsolated: geometry.isIsolated
    readonly property bool isIslandSupported: geometry.isIslandSupported
    readonly property bool isIslandActive: geometry.isIslandActive
    readonly property bool isIslandNotch: geometry.isIslandNotch
    readonly property bool isIslandPill: geometry.isIslandPill
    // Deprecated aliases: read from geometry. Delete in Phase 7.
    readonly property real topPad: geometry.padStart
    readonly property real bottomPad: geometry.padEnd
    readonly property real leftPad: geometry.padStart
    readonly property real rightPad: geometry.padEnd
    readonly property real islandPad: isIslandPill ? MatusConfig.bar.island.edgeMargin : 0
    readonly property int frameInset: geometry.frameInset
    readonly property real contentHeight: geometry.thickness
    readonly property real contentWidth: geometry.thickness
    readonly property real insetWidth: root.width - 2 * frameInset
    readonly property real insetHeight: root.height - 2 * frameInset
    // Deprecated aliases of the geometry barRect spans. Delete in Phase 7.
    readonly property real barWidth: geometry.barRect.width
    // Vertical analog of barWidth: bar.width is percent of screen height when vertical.
    readonly property real barLength: geometry.barRect.height
    readonly property bool mergedWithFrame: geometry.mergedWithFrame
    readonly property color barColor: Theming.surface

    // Island Mode Geometry
    readonly property bool islandExpanded: dynamicIsland ? (dynamicIsland.isExpanded && !dynamicIsland.notifPopupActive) : false
    readonly property bool needsKeyboardFocus: isIslandActive && dynamicIsland && dynamicIsland.isExpanded && dynamicIsland.keyboardEngaged

    // Isolated Layout Geometry
    readonly property real islandSideMargin: geometry.islandSideMargin
    readonly property real islandPadding: Theming.spacingMd
    readonly property real leftSectionWidth: leftSection ? leftSection.contentWidth : 0
    readonly property real middleSectionWidth: middleSection ? middleSection.contentWidth : 0
    readonly property real rightSectionWidth: rightSection ? rightSection.contentWidth : 0
    readonly property bool hasLeftSection: leftSectionWidth > 0
    readonly property bool hasMiddleSection: (!isIslandActive || isVertical) && middleSectionWidth > 0
    readonly property bool hasRightSection: rightSectionWidth > 0
    readonly property real leftIslandWidth: hasLeftSection ? (leftSectionWidth + 2 * islandPadding) : 0
    readonly property real middleIslandWidth: hasMiddleSection ? (middleSectionWidth + 2 * islandPadding) : 0
    readonly property real rightIslandWidth: hasRightSection ? (rightSectionWidth + 2 * islandPadding) : 0
    // Vertical twins: island length along the bar (section contentHeight is the
    // length for vertical sections, the thickness for horizontal ones).
    readonly property real leftIslandHeight: hasLeftSection ? (leftSection.contentHeight + 2 * islandPadding) : 0
    readonly property real middleIslandHeight: hasMiddleSection ? (middleSection.contentHeight + 2 * islandPadding) : 0
    readonly property real rightIslandHeight: hasRightSection ? (rightSection.contentHeight + 2 * islandPadding) : 0

    // barTopY / barBottomY: Y coordinates of the bar's top and bottom edges; used by overlays to anchor.
    // Deprecated aliases of the geometry edge positions. Delete in Phase 7.
    readonly property real barTopY: isBottom ? (root.height - ((mergedWithFrame ? 0 : frameInset) + contentHeight + geometry.padEnd)) : ((mergedWithFrame ? 0 : frameInset) + geometry.padStart)
    readonly property real barBottomY: isBottom ? (root.height - ((mergedWithFrame ? 0 : frameInset) + geometry.padEnd)) : ((mergedWithFrame ? 0 : frameInset) + geometry.padStart + contentHeight)
    // Side twins for Phase 1 contentArea rotation; 0 on horizontal keeps misuse obvious.
    // Deprecated aliases of the geometry edge positions. Delete in Phase 7.
    readonly property real barLeftX: isVertical ? geometry.startPos : 0
    readonly property real barRightX: isVertical ? geometry.endPos : 0
    // Island far edge: distance from the active screen edge to the island's
    // far edge. Single source for clearance, reservation, and hide distance —
    // bottom/top Ys derive from it so the two orientations can't drift.
    readonly property real islandFarEdge: (mergedWithFrame ? 0 : frameInset) + (isVertical ? (isIslandNotch ? 0 : topPad) : islandPad) + Math.floor(Theming.barPadding / 2) + (Theming.barHeight + Theming.islandHeight) / 2
    readonly property real islandBottomY: islandFarEdge
    readonly property real islandTopY: root.height - islandFarEdge
    // Clearance edges for overlays (OSD/popouts): whichever of bar and island
    // reaches furthest from the screen edge, so a lowered island is never overlapped.
    readonly property real clearanceBottomY: isIslandPill ? Math.max(barBottomY, islandBottomY) : barBottomY
    readonly property real clearanceTopY: isIslandPill ? Math.min(barTopY, islandTopY) : barTopY
    // Clearance as a distance from the active edge (bottom-anchored overlays need the distance, not the Y).
    readonly property real clearanceDistance: isBottom ? (root.height - clearanceTopY) : clearanceBottomY
    // Side distance for Phase 1 side-anchored overlays; unused on horizontal.
    readonly property real clearanceDistanceX: isVertical ? (isLeftBar ? barRightX : (root.width - barLeftX)) : 0
    readonly property int barReservationZone: MatusConfig.bar.autoHide !== "off" ? -1 : (isVertical ? ((mergedWithFrame ? 0 : frameInset) + contentWidth + (isRightBar ? rightPad : leftPad)) : Math.max(((mergedWithFrame ? 0 : frameInset) + contentHeight + (isBottom ? bottomPad : topPad)), isIslandPill ? Math.round(islandFarEdge) : 0))

    // --- Screen & Monitor State ---
    readonly property HyprlandMonitor monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)
    readonly property bool effectiveAutoHide: fullscreen || MatusConfig.bar.autoHide === "always" || (MatusConfig.bar.autoHide === "smart" && hasWindows)
    // Vertical island follows its own IslandSettings auto-hide, not the bar's.
    readonly property bool islandEffectiveAutoHide: fullscreen || MatusConfig.bar.island.autoHide === "always" || (MatusConfig.bar.island.autoHide === "smart" && hasWindows)

    readonly property string visibleSpecialWsName: {
        if (!monitor || !monitor.lastIpcObject)
            return ""

        const sp = monitor.lastIpcObject.specialWorkspace
        return (sp && sp.name) ? sp.name : ""
    }
    readonly property var specialWorkspace: {
        if (visibleSpecialWsName === "")
            return null

        return Hyprland.workspaces.values.find(ws => ws.name === visibleSpecialWsName) || null
    }
    readonly property bool hasWindows: {
        if (specialWorkspace)
            return specialWorkspace.toplevels.values.length > 0

        return (monitor && monitor.activeWorkspace) ? monitor.activeWorkspace.toplevels.values.length > 0 : false
    }

    // --- Reveal & Motion State ---
    readonly property bool hoverZoneActive: effectiveAutoHide && !fullscreen
    readonly property bool islandHoverZoneActive: islandEffectiveAutoHide && !fullscreen
    readonly property real topEdgeHoverWidth: 3 * Theming.spacingMd + Math.round(300 * Theming.paddingMultiplier) + Math.round(160 * Theming.paddingMultiplier) + (7 * Math.round(35 * Theming.paddingMultiplier) + 6 * Theming.spacingSm) + Theming.panelPadding * 2 + Math.round(58 * Theming.paddingMultiplier) + Theming.panelPadding * 2
    // Reveal state owned by BarState. These aliases keep every existing
    // reader working; BarState drives progress and translates.
    readonly property real revealProgress: state.revealProgress
    readonly property real islandRevealProgress: state.islandRevealProgress
    // Vertical: top-centered island/dashboard never pull the side bar in;
    // parked side popouts (pendingBarReveals) still force it.
    readonly property bool reveal: !MatusLockService.locked && !MatusLockService.lockPending && (!effectiveAutoHide || (hoverZoneActive && (topHoverZone.hovered || contentHoverZone.hovered || bottomHoverZone.hovered || islandHoverZone.hovered)) || (MatusOverlays.activePopups > 0 && !(isVertical && MatusOverlays.activeOverlay && (MatusOverlays.activeOverlay === dynamicIsland || MatusOverlays.activeOverlay.isEdgeAnchored === true) && MatusOverlays.pendingBarReveals === 0)) || (!isVertical && isIslandActive && MatusConfig.bar.island.osd && (MatusOsdModel.progressActive || MatusOsdModel.textActive)) || (!isVertical && isIslandActive && MatusConfig.bar.island.notificationsPopup && MatusNotificationService.popups.length > 0))
    // Vertical pill island hides like the dock: its own top-edge trigger,
    // independent of the side bar hover zones.
    readonly property bool islandReveal: (!isVertical || !isIslandActive) ? reveal : (!MatusLockService.locked && !MatusLockService.lockPending && (!islandEffectiveAutoHide || islandTopHoverZone.hovered || (dynamicIsland && dynamicIsland.isHovered) || root.islandExpanded || (isIslandActive && MatusConfig.bar.island.osd && (MatusOsdModel.progressActive || MatusOsdModel.textActive)) || (isIslandActive && MatusConfig.bar.island.notificationsPopup && MatusNotificationService.popups.length > 0)))
    readonly property real revealTranslateY: state.revealTranslateY
    readonly property real revealTranslateX: state.revealTranslateX
    readonly property real islandRevealTranslateY: state.islandRevealTranslateY
    readonly property real orientationOffsetX: state.orientationOffsetX
    readonly property real orientationOffsetY: state.orientationOffsetY

    // --- Functions ---
    // Deprecated: use geometry.anchorFor. Delete in Phase 7.
    function getSectionAnchorX(section, panelWidth, overshootBuffer) {
        return geometry.anchorFor(section, panelWidth, overshootBuffer)
    }

    // Deprecated: use geometry.anchorFor. Delete in Phase 7.
    function getSectionAnchorY(section, panelHeight, overshootBuffer) {
        return geometry.anchorFor(section, panelHeight, overshootBuffer)
    }

    function getSectionForWidget(widgetId) {
        if (MatusConfig.bar.leftLayout.indexOf(widgetId) >= 0)
            return "left"

        if (MatusConfig.bar.middleLayout.indexOf(widgetId) >= 0)
            return "middle"

        return "right"
    }

    function getWidgetItem(widgetId) {
        if (!widgetId)
            return null

        if (leftSection) {
            const item = leftSection.getWidgetItem(widgetId)
            if (item)
                return item
        }
        if (middleSection) {
            const item = middleSection.getWidgetItem(widgetId)
            if (item)
                return item
        }
        if (rightSection) {
            const item = rightSection.getWidgetItem(widgetId)
            if (item)
                return item
        }
        return null
    }

    // Resolve which bar section a widget Item belongs to by walking its parent
    // chain — layout-config lookup can't distinguish repeatable widgets (e.g.
    // multiple visualisers placed across sections).
    function getSectionForWidgetItem(item) {
        let node = item
        while (node) {
            if (node === leftSection)
                return "left"

            if (node === middleSection)
                return "middle"

            if (node === rightSection)
                return "right"

            node = node.parent
        }
        return "right"
    }

    function getWidgetUrl(widgetId) {
        if (widgetId.includes("/") || widgetId.includes("\\") || widgetId.includes("..")) {
            MatusLogger.warn("Bar", "Rejected widget id with path separators: " + widgetId)
            return ""
        }
        const formatted = widgetId.charAt(0).toUpperCase() + widgetId.slice(1)
        return Qt.resolvedUrl("Widgets/" + formatted + ".qml")
    }

    function isWidgetVisible(widgetId) {
        switch (widgetId) {
        case "powerProfileToggle":
            return true
        case "themeToggle":
            return !MatusConfig.wallpaper.useCustomGenerator
        case "audioVisualiser":
            return MatusAudioService.hasOutput && MatusCavaService.enabled
        default:
            return true
        }
    }

    anchors.fill: parent
    z: 2

    onIsBottomChanged: {
        if (!MatusOverlays.shellReady)
            return
        if (isVertical)
            orientationAnimY.restart()
        else
            orientationAnim.restart()
    }

    onIsVerticalChanged: {
        if (!MatusOverlays.shellReady)
            return
        if (isVertical)
            orientationAnimY.restart()
        else
            orientationAnim.restart()
    }

    onIsLeftBarChanged: {
        if (MatusOverlays.shellReady && isVertical)
            orientationAnimY.restart()
    }

    Component.onCompleted: {
        MatusOverlays.barContent = root
    }

    // --- Child Objects ---
    // Single geometry source for the bar (orientation/edge, along/across sizes,
    // section anchors, screen projector). Consumers speak along/across only.
    BarGeometry {
        id: geometry

        windowWidth: root.width
        windowHeight: root.height
    }

    // Reveal state owner. BarContent keeps the reveal expressions (they
    // reference hover ids only visible here); state drives progress,
    // orientation offsets, and hide-distance translates.
    BarState {
        id: state

        barReveal: root.reveal
        islandReveal: root.islandReveal
        thickness: root.contentHeight
        edgePadStart: root.topPad
        edgePadEnd: root.bottomPad
        islandFarEdge: root.islandFarEdge
        isBottom: root.isBottom
        isVertical: root.isVertical
        isRightBar: root.isRightBar
        isIslandPill: root.isIslandPill
        isIslandActive: root.isIslandActive
    }

    NumberAnimation {
        id: orientationAnim

        target: root
        property: "orientationOffsetX"
        from: -Math.round(root.width > 0 ? root.width : 1920)
        to: 0
        duration: MatusMotion.durationDefaultSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveDefaultSpatial
    }

    NumberAnimation {
        id: orientationAnimY

        target: root
        property: "orientationOffsetY"
        from: Math.round(root.height > 0 ? root.height : 1080)
        to: 0
        duration: MatusMotion.durationDefaultSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveDefaultSpatial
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
        readonly property real topStripHeight: root.isIslandActive ? islandEdgeHoverArea.height : dashboardTopHoverArea.height
        readonly property real edgeGap: (root.mergedWithFrame ? 0 : root.frameInset) + (root.reveal ? (geometry.edge === 0 ? geometry.padStart : geometry.padEnd) : 0) + Math.floor(Theming.barPadding / 2)
        readonly property real alongPos: geometry.orientation === 1 ? topStripHeight : 0
        readonly property real alongSize: geometry.orientation === 1 ? (geometry.windowHeight - alongPos) : geometry.windowWidth
        readonly property real acrossPos: geometry.edge === 0 ? 0 : ((geometry.orientation === 1 ? geometry.windowWidth : geometry.windowHeight) - edgeGap)
        readonly property var hoverRect: geometry.project({
            alongPos: alongPos,
            acrossPos: acrossPos,
            alongSize: alongSize,
            acrossSize: edgeGap
        })

        visible: root.hoverZoneActive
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

        readonly property real contentAcrossPos: geometry.orientation === 1 ? contentArea.x : contentArea.y
        readonly property real contentAcrossSize: geometry.orientation === 1 ? contentArea.width : contentArea.height
        readonly property real bufferAcrossPos: geometry.edge === 0 ? contentAcrossPos + contentAcrossSize : contentAcrossPos - Theming.barHeight
        readonly property var bufferRect: geometry.project({
            alongPos: 0,
            acrossPos: bufferAcrossPos,
            alongSize: geometry.orientation === 1 ? geometry.windowHeight : geometry.windowWidth,
            acrossSize: Theming.barHeight
        })

        visible: root.hoverZoneActive && root.reveal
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
        id: islandHoverBridge

        readonly property real islandTopAbs: geometry.edge === 0 ? (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((Theming.barHeight - Theming.islandHeight) / 2)) : (geometry.windowHeight - (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((Theming.barHeight - Theming.islandHeight) / 2) + Theming.islandHeight))
        readonly property real islandBottomAbs: geometry.edge === 0 ? (islandTopAbs + Theming.islandHeight) : (geometry.windowHeight - (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((Theming.barHeight - Theming.islandHeight) / 2)))
        readonly property real bridgeAcrossPos: geometry.edge === 0 ? (contentArea.y + contentArea.height + Theming.barHeight) : islandBottomAbs
        readonly property real bridgeAcrossSize: geometry.edge === 0 ? Math.max(0, islandTopAbs - bridgeAcrossPos) : Math.max(0, (contentArea.y - Theming.barHeight) - islandBottomAbs)
        readonly property var bridgeRect: geometry.project({
            alongPos: 0,
            acrossPos: bridgeAcrossPos,
            alongSize: geometry.windowWidth,
            acrossSize: bridgeAcrossSize
        })

        visible: root.hoverZoneActive && root.reveal && root.isIslandPill && geometry.orientation === 0
        z: 9999
        x: bridgeRect.x
        y: bridgeRect.y
        width: bridgeRect.width
        height: bridgeRect.height

        HoverHandler {
            id: islandHoverZone
        }
    }

    // Top-edge trigger for the vertical island (dock bottomEdgeArea twin).
    // Grows on reveal down to the island bottom (expands, never shrinks, so
    // a stationary cursor stays hovered) — wider forgiveness to stay revealed.
    // Centered DashHome-width strip so the island reveals from the same top
    // area as the dashboard, not from any top hover. Vertical-only: its
    // along axis is down from the top bezel and across is centered.
    Item {
        id: islandEdgeHoverArea

        readonly property real stripAlongSize: (geometry.mergedWithFrame ? 0 : geometry.frameInset) + geometry.padStart + (root.islandReveal ? (dynamicIsland ? dynamicIsland.compactHeight : Theming.islandHeight) + 6 : 6)
        readonly property real stripAcrossSize: Math.min(geometry.windowWidth, root.topEdgeHoverWidth)
        readonly property var stripRect: geometry.project({
            alongPos: 0,
            acrossPos: (geometry.windowWidth - stripAcrossSize) / 2,
            alongSize: stripAlongSize,
            acrossSize: stripAcrossSize
        })

        visible: root.islandHoverZoneActive && geometry.orientation === 1 && root.isIslandActive
        z: 9999
        x: stripRect.x
        y: stripRect.y
        width: stripRect.width
        height: stripRect.height

        HoverHandler {
            id: islandTopHoverZone
        }
    }

    // Non-island vertical twin: hovering the top edge opens the dashboard
    // popout (EdgeAnchoredTop). Open-only on enter; it closes via outside
    // click like any popout, so there is no height flap on leave. Same
    // centered strip as the island trigger, with a static height.
    Item {
        id: dashboardTopHoverArea

        readonly property real stripAlongSize: (geometry.mergedWithFrame ? 0 : geometry.frameInset) + 6
        readonly property real stripAcrossSize: Math.min(geometry.windowWidth, root.topEdgeHoverWidth)
        readonly property var stripRect: geometry.project({
            alongPos: 0,
            acrossPos: (geometry.windowWidth - stripAcrossSize) / 2,
            alongSize: stripAlongSize,
            acrossSize: stripAcrossSize
        })

        visible: geometry.orientation === 1 && !root.isIslandActive && !root.fullscreen && !MatusLockService.locked && !MatusLockService.lockPending
        z: 9999
        x: stripRect.x
        y: stripRect.y
        width: stripRect.width
        height: stripRect.height

        HoverHandler {
            id: dashboardTopHoverZone

            onHoveredChanged: {
                if (hovered && !MatusOverlays.activeOverlay)
                    MatusOverlays.toggleDashboard("home", null)
            }
        }
    }

    // Fullscreen click-outside catcher for Dynamic Island
    MouseArea {
        id: islandOutsideClickCatcher

        anchors.fill: parent
        visible: root.isIslandActive && root.islandExpanded
        z: 1
        onClicked: {
            if (dynamicIsland)
                dynamicIsland.close()
        }
    }

    // Widget area — hosts the three layout sections (left / middle / right)
    // Projected rect: along is the bar length inset once by barPadding (or
    // the side margin when isolated); across is one barHeight inset from
    // the bar edge with the old floor/ceil half-padding split (§10).
    Item {
        id: contentArea

        readonly property real sideMargin: geometry.frameInset + geometry.islandSideMargin
        readonly property real windowAlong: geometry.orientation === 1 ? geometry.windowHeight : geometry.windowWidth
        readonly property real alongPos: geometry.isIsolated ? sideMargin : ((geometry.orientation === 1 ? geometry.barRect.y : geometry.barRect.x) + Theming.barPadding)
        readonly property real acrossPos: geometry.startPos + (geometry.edge === 0 ? Math.floor(Theming.barPadding / 2) : (Theming.barPadding - Math.floor(Theming.barPadding / 2)))
        readonly property real alongSize: geometry.isIsolated ? (windowAlong - 2 * sideMargin) : (geometry.length - 2 * Theming.barPadding)
        readonly property var contentRect: geometry.project({
            alongPos: alongPos,
            acrossPos: acrossPos,
            alongSize: alongSize,
            acrossSize: Theming.barHeight
        })

        z: 2
        visible: !root.effectiveAutoHide || root.reveal || root.revealProgress > 0
        x: contentRect.x
        y: contentRect.y
        width: contentRect.width
        height: contentRect.height

        // Hitboxes for isolated / island mode (consumed by ShellMask)
        // One barHeight-thick rect per island, nudged half a padding across
        // so the mask covers the capsule edge. Reveal slides across, flip slides along.
        Item {
            id: leftIslandHitbox

            readonly property real hitboxAlongSize: geometry.orientation === 1 ? root.leftIslandHeight : root.leftIslandWidth
            readonly property var hitboxRect: geometry.project({
                alongPos: 0,
                acrossPos: -Math.floor(Theming.barPadding / 2),
                alongSize: hitboxAlongSize,
                acrossSize: geometry.thickness
            })
            readonly property real alongOffset: geometry.orientation === 1 ? root.orientationOffsetY : root.orientationOffsetX
            readonly property real acrossOffset: geometry.orientation === 1 ? root.revealTranslateX : root.revealTranslateY
            readonly property var offsetDelta: geometry.project({
                alongPos: alongOffset,
                acrossPos: acrossOffset,
                alongSize: 0,
                acrossSize: 0
            })

            visible: root.isIsolated && root.hasLeftSection
            x: hitboxRect.x
            y: hitboxRect.y
            width: hitboxRect.width
            height: hitboxRect.height

            transform: Translate {
                x: offsetDelta.x
                y: offsetDelta.y
            }
        }

        Item {
            id: middleIslandHitbox

            readonly property real hitboxAlongSize: geometry.orientation === 1 ? root.middleIslandHeight : root.middleIslandWidth
            readonly property var hitboxRect: geometry.project({
                alongPos: (contentArea.alongSize - hitboxAlongSize) / 2,
                acrossPos: -Math.floor(Theming.barPadding / 2),
                alongSize: hitboxAlongSize,
                acrossSize: geometry.thickness
            })
            readonly property real alongOffset: geometry.orientation === 1 ? root.orientationOffsetY : root.orientationOffsetX
            readonly property real acrossOffset: geometry.orientation === 1 ? root.revealTranslateX : root.revealTranslateY
            readonly property var offsetDelta: geometry.project({
                alongPos: alongOffset,
                acrossPos: acrossOffset,
                alongSize: 0,
                acrossSize: 0
            })

            visible: root.isIsolated && root.hasMiddleSection
            x: hitboxRect.x
            y: hitboxRect.y
            width: hitboxRect.width
            height: hitboxRect.height

            transform: Translate {
                x: offsetDelta.x
                y: offsetDelta.y
            }
        }

        Item {
            id: rightIslandHitbox

            readonly property real hitboxAlongSize: geometry.orientation === 1 ? root.rightIslandHeight : root.rightIslandWidth
            readonly property var hitboxRect: geometry.project({
                alongPos: contentArea.alongSize - hitboxAlongSize,
                acrossPos: -Math.floor(Theming.barPadding / 2),
                alongSize: hitboxAlongSize,
                acrossSize: geometry.thickness
            })
            readonly property real alongOffset: geometry.orientation === 1 ? root.orientationOffsetY : root.orientationOffsetX
            readonly property real acrossOffset: geometry.orientation === 1 ? root.revealTranslateX : root.revealTranslateY
            readonly property var offsetDelta: geometry.project({
                alongPos: alongOffset,
                acrossPos: acrossOffset,
                alongSize: 0,
                acrossSize: 0
            })

            visible: root.isIsolated && root.hasRightSection
            x: hitboxRect.x
            y: hitboxRect.y
            width: hitboxRect.width
            height: hitboxRect.height

            transform: Translate {
                x: offsetDelta.x
                y: offsetDelta.y
            }
        }

        // Slide layer — reveal axis tracks hide direction; the HoverHandler lives here so hover
        // follows the content mid-slide (bar-panels.md §7.3). Offset by the
        // reveal distance across the bar and the flip slide along it.
        Item {
            id: contentLayout

            readonly property real slideAlongOffset: geometry.orientation === 1 ? root.orientationOffsetY : root.orientationOffsetX
            readonly property real slideAcrossOffset: geometry.orientation === 1 ? (root.revealTranslateX + root.orientationOffsetX) : root.revealTranslateY
            readonly property var slideRect: geometry.project({
                alongPos: slideAlongOffset,
                acrossPos: slideAcrossOffset,
                alongSize: contentArea.alongSize,
                acrossSize: Theming.barHeight
            })

            x: slideRect.x
            y: slideRect.y
            width: slideRect.width
            height: slideRect.height

            HoverHandler {
                id: contentHoverZone
            }

            MatusBarSection {
                id: leftSection

                readonly property real sectionPad: (geometry.isFloatIsolated || geometry.isConnectedIsolated) ? root.islandPadding : (geometry.isTransparent ? 0 : Theming.spacingMd)
                readonly property real sectionAlongSize: geometry.orientation === 1 ? height : width
                readonly property real sectionAcrossSize: geometry.orientation === 1 ? width : height
                readonly property var sectionRect: geometry.project({
                    alongPos: sectionPad,
                    acrossPos: (Theming.barHeight - sectionAcrossSize) / 2,
                    alongSize: sectionAlongSize,
                    acrossSize: sectionAcrossSize
                })

                bar: root
                sectionName: "left"
                layout: MatusConfig.bar.leftLayout
                orientation: geometry.orientation
                x: sectionRect.x
                y: sectionRect.y
            }

            MatusBarSection {
                id: middleSection

                readonly property real sectionAlongSize: geometry.orientation === 1 ? height : width
                readonly property real sectionAcrossSize: geometry.orientation === 1 ? width : height
                readonly property var sectionRect: geometry.project({
                    alongPos: (contentArea.alongSize - sectionAlongSize) / 2,
                    acrossPos: (Theming.barHeight - sectionAcrossSize) / 2,
                    alongSize: sectionAlongSize,
                    acrossSize: sectionAcrossSize
                })

                bar: root
                // Vertical island anchors top-center, so the middle column stays.
                visible: !root.isIslandActive || geometry.orientation === 1
                sectionName: "middle"
                layout: MatusConfig.bar.middleLayout
                pinCenterWidget: true
                orientation: geometry.orientation
                x: sectionRect.x
                y: sectionRect.y
            }

            MatusBarSection {
                id: rightSection

                readonly property real sectionPad: (geometry.isFloatIsolated || geometry.isConnectedIsolated) ? root.islandPadding : (geometry.isTransparent ? 0 : Theming.spacingMd)
                readonly property real sectionAlongSize: geometry.orientation === 1 ? height : width
                readonly property real sectionAcrossSize: geometry.orientation === 1 ? width : height
                readonly property var sectionRect: geometry.project({
                    alongPos: contentArea.alongSize - sectionAlongSize - sectionPad,
                    acrossPos: (Theming.barHeight - sectionAcrossSize) / 2,
                    alongSize: sectionAlongSize,
                    acrossSize: sectionAcrossSize
                })

                bar: root
                sectionName: "right"
                layout: MatusConfig.bar.rightLayout
                orientation: geometry.orientation
                x: sectionRect.x
                y: sectionRect.y
            }
        }
    }

    // Island input mask: root-level twin of the loader below, so the mask
    // rect equals the island rect by construction in every orientation.
    // Projected in along/across space: vertical islands anchor top-center,
    // horizontal ones center on the bar row (same top-center family).
    Item {
        id: dynamicIslandHitbox

        readonly property real islandWidth: dynamicIsland ? (dynamicIsland.width > 0 ? dynamicIsland.width : dynamicIsland.currentWidth) : 0
        readonly property real islandHeight: dynamicIsland ? (dynamicIsland.height > 0 ? dynamicIsland.height : dynamicIsland.currentHeight) : 0
        readonly property real islandAlongPos: geometry.orientation === 1 ? (root.isIslandNotch ? 0 : root.topPad) : ((geometry.windowWidth - islandWidth) / 2)
        readonly property real islandAcrossPos: geometry.orientation === 1 ? ((geometry.windowWidth - islandWidth) / 2) : (geometry.edge === 0 ? (root.isIslandNotch ? 0 : (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((contentArea.height - (dynamicIsland ? dynamicIsland.compactHeight : Theming.islandHeight)) / 2))) : (geometry.windowHeight - islandHeight - (root.isIslandNotch ? 0 : (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((contentArea.height - (dynamicIsland ? dynamicIsland.compactHeight : Theming.islandHeight)) / 2)))))
        readonly property var islandRect: geometry.project({
            alongPos: islandAlongPos,
            acrossPos: islandAcrossPos,
            alongSize: geometry.orientation === 1 ? islandHeight : islandWidth,
            acrossSize: geometry.orientation === 1 ? islandWidth : islandHeight
        })
        readonly property real alongOffset: geometry.orientation === 1 ? (root.orientationOffsetY + root.islandRevealTranslateY) : root.orientationOffsetX
        readonly property real acrossOffset: geometry.orientation === 1 ? 0 : root.islandRevealTranslateY
        readonly property var offsetDelta: geometry.project({
            alongPos: alongOffset,
            acrossPos: acrossOffset,
            alongSize: 0,
            acrossSize: 0
        })

        visible: root.isIslandActive
        x: islandRect.x
        y: islandRect.y
        width: islandRect.width
        height: islandRect.height
        transform: Translate {
            x: offsetDelta.x
            y: offsetDelta.y
        }
    }

    // Dynamic Island: standalone surface element uncoupled from the middle bar section.
    // Loader-gated: the island subtree (dashboard grid, service Connections, shadow
    // layer) must not construct in float/connected modes where it can never show.
    Loader {
        id: dynamicIslandLoader

        active: root.isIslandActive
        x: dynamicIslandHitbox.islandRect.x
        y: dynamicIslandHitbox.islandRect.y
        z: 10

        sourceComponent: DynamicIsland {
            bar: root

            transform: Translate {
                x: dynamicIslandHitbox.offsetDelta.x
                y: dynamicIslandHitbox.offsetDelta.y
            }
        }
    }

    // Reveal progress animation lives in BarState (MatusMotion tokens).
}

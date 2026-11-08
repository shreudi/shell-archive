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
    readonly property bool isBottom: MatusConfig.bar.position === "bottom"
    readonly property bool isVertical: MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right"
    readonly property bool isLeftBar: MatusConfig.bar.position === "left"
    readonly property bool isRightBar: MatusConfig.bar.position === "right"
    readonly property bool isTransparent: MatusConfig.bar.mode === "transparent"
    readonly property bool isFloat: MatusConfig.bar.mode === "float"
    readonly property bool isFloatFree: isFloat && MatusConfig.bar.floatStyle !== "isolated"
    readonly property bool isFloatIsolated: isFloat && MatusConfig.bar.floatStyle === "isolated"
    readonly property bool isWaterdrop: MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "waterdrop"
    readonly property bool isHugging: MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "hugging"
    readonly property bool isConnectedIsolated: MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "isolated"
    readonly property bool isIsolated: isFloatIsolated || isConnectedIsolated || isTransparent
    readonly property bool isIslandSupported: isVertical || isIsolated
    readonly property bool isIslandActive: isIslandSupported && MatusConfig.bar.island.enabled
    readonly property bool isIslandNotch: isIslandActive && (isConnectedIsolated || (isVertical && MatusConfig.bar.mode === "connected") || MatusConfig.bar.islandStyle === "notch")
    readonly property bool isIslandPill: isIslandActive && !isIslandNotch
    readonly property real topPad: !isBottom ? ((isFloat || isTransparent || isIslandPill) ? MatusConfig.bar.floatEdgeMargin : 0) : 0
    readonly property real bottomPad: isBottom ? ((isFloat || isTransparent || isIslandPill) ? MatusConfig.bar.floatEdgeMargin : 0) : 0
    readonly property real leftPad: isLeftBar ? ((isFloat || isTransparent || isIslandPill) ? MatusConfig.bar.floatEdgeMargin : 0) : 0
    readonly property real rightPad: isRightBar ? ((isFloat || isTransparent || isIslandPill) ? MatusConfig.bar.floatEdgeMargin : 0) : 0
    readonly property real islandPad: isIslandPill ? MatusConfig.bar.island.edgeMargin : 0
    readonly property int frameInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property real contentHeight: Theming.barHeight + Theming.barPadding
    readonly property real contentWidth: Theming.barHeight + Theming.barPadding
    readonly property real insetWidth: root.width - 2 * frameInset
    readonly property real insetHeight: root.height - 2 * frameInset
    // Effective bar width: full inset when hugging (edge-to-edge), centered percentage otherwise
    readonly property real barWidth: isHugging ? insetWidth : insetWidth * MatusConfig.bar.width / 100
    // Vertical analog of barWidth: bar.width is percent of screen height when vertical.
    readonly property real barLength: isHugging ? insetHeight : insetHeight * MatusConfig.bar.width / 100
    readonly property bool mergedWithFrame: (isHugging || isWaterdrop || isConnectedIsolated) && frameInset > 0
    readonly property color barColor: Theming.surface

    // Island Mode Geometry
    readonly property bool islandExpanded: dynamicIsland ? (dynamicIsland.isExpanded && !dynamicIsland.notifPopupActive) : false
    readonly property bool needsKeyboardFocus: isIslandActive && dynamicIsland && dynamicIsland.isExpanded && dynamicIsland.keyboardEngaged

    // Isolated Layout Geometry
    readonly property real islandSideMargin: isConnectedIsolated ? 0 : MatusConfig.bar.floatSideMargin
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
    readonly property real barTopY: isBottom ? (root.height - ((mergedWithFrame ? 0 : frameInset) + contentHeight + bottomPad)) : ((mergedWithFrame ? 0 : frameInset) + topPad)
    readonly property real barBottomY: isBottom ? (root.height - ((mergedWithFrame ? 0 : frameInset) + bottomPad)) : ((mergedWithFrame ? 0 : frameInset) + contentHeight + topPad)
    // Side twins for Phase 1 contentArea rotation; 0 on horizontal keeps misuse obvious.
    readonly property real barLeftX: isVertical ? (isRightBar ? (root.width - ((mergedWithFrame ? 0 : frameInset) + contentWidth + rightPad)) : ((mergedWithFrame ? 0 : frameInset) + leftPad)) : 0
    readonly property real barRightX: isVertical ? (isRightBar ? (root.width - ((mergedWithFrame ? 0 : frameInset) + rightPad)) : ((mergedWithFrame ? 0 : frameInset) + contentWidth + leftPad)) : 0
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
    property real revealProgress: 0
    property real islandRevealProgress: 0
    // Vertical: top-centered island/dashboard never pull the side bar in;
    // parked side popouts (pendingBarReveals) still force it.
    readonly property bool reveal: !MatusLockService.locked && !MatusLockService.lockPending && (!effectiveAutoHide || (hoverZoneActive && (topHoverZone.hovered || contentHoverZone.hovered || bottomHoverZone.hovered || islandHoverZone.hovered)) || (MatusOverlays.activePopups > 0 && !(isVertical && MatusOverlays.activeOverlay && (MatusOverlays.activeOverlay === dynamicIsland || MatusOverlays.activeOverlay.isEdgeAnchored === true) && MatusOverlays.pendingBarReveals === 0)) || (!isVertical && isIslandActive && MatusConfig.bar.island.osd && (MatusOsdModel.progressActive || MatusOsdModel.textActive)) || (!isVertical && isIslandActive && MatusConfig.bar.island.notificationsPopup && MatusNotificationService.popups.length > 0))
    // Vertical pill island hides like the dock: its own top-edge trigger,
    // independent of the side bar hover zones.
    readonly property bool islandReveal: (!isVertical || !isIslandActive) ? reveal : (!MatusLockService.locked && !MatusLockService.lockPending && (!islandEffectiveAutoHide || islandTopHoverZone.hovered || (dynamicIsland && dynamicIsland.isHovered) || root.islandExpanded || (isIslandActive && MatusConfig.bar.island.osd && (MatusOsdModel.progressActive || MatusOsdModel.textActive)) || (isIslandActive && MatusConfig.bar.island.notificationsPopup && MatusNotificationService.popups.length > 0)))
    readonly property real revealTranslateY: (1 - Math.min(1, revealProgress)) * (isBottom ? 1 : -1) * (root.contentHeight + (isBottom ? root.bottomPad : root.topPad) + Math.round(10 * Theming.paddingMultiplier))
    readonly property real revealTranslateX: isVertical ? ((1 - Math.min(1, revealProgress)) * (isRightBar ? 1 : -1) * (contentWidth + (isRightBar ? rightPad : leftPad) + Math.round(10 * Theming.paddingMultiplier))) : 0
    // Island hide distance is its far edge plus overshoot: a lowered island
    // must travel far enough to fully leave the screen even when shorter
    // than the bar row.
    readonly property real islandRevealTranslateY: (isVertical && isIslandActive) ? ((1 - Math.min(1, islandRevealProgress)) * (isBottom ? 1 : -1) * (islandFarEdge + Math.round(10 * Theming.paddingMultiplier))) : (isIslandPill ? ((1 - Math.min(1, revealProgress)) * (isBottom ? 1 : -1) * (islandFarEdge + Math.round(10 * Theming.paddingMultiplier))) : revealTranslateY)
    property real orientationOffsetX: 0
    property real orientationOffsetY: 0

    // --- Functions ---
    function getSectionAnchorX(section, panelWidth, overshootBuffer) {
        if (isIsolated) {
            const sideMargin = frameInset + islandSideMargin
            if (section === "right") {
                const rightIslandRight = root.width - sideMargin
                return Math.max(Theming.barPadding, rightIslandRight - panelWidth - overshootBuffer)
            } else if (section === "middle") {
                return Math.max(Theming.barPadding, (root.width - panelWidth) / 2 - overshootBuffer)
            } else {
                return sideMargin
            }
        }

        const barLeft = !isHugging ? ((root.width - barWidth) / 2) : frameInset
        const contentLeft = barLeft + Theming.barPadding
        const contentRight = barLeft + barWidth - Theming.barPadding
        const contentCenter = barLeft + barWidth / 2
        if (section === "right")
            return Math.max(Theming.barPadding, contentRight - panelWidth - overshootBuffer)
        else if (section === "middle")
            return Math.max(Theming.barPadding, contentCenter - panelWidth / 2 - overshootBuffer)
        else
            return contentLeft
    }

    function getSectionAnchorY(section, panelHeight, overshootBuffer) {
        if (isIsolated) {
            const sideMargin = frameInset + islandSideMargin
            if (section === "right") {
                const bottomIslandBottom = root.height - sideMargin
                return Math.max(Theming.barPadding, bottomIslandBottom - panelHeight - overshootBuffer)
            } else if (section === "middle") {
                return Math.max(Theming.barPadding, (root.height - panelHeight) / 2 - overshootBuffer)
            } else {
                return sideMargin
            }
        }
        const barTop = !isHugging ? ((root.height - barLength) / 2) : frameInset
        const contentTop = barTop + Theming.barPadding
        const contentBottom = barTop + barLength - Theming.barPadding
        const contentCenter = barTop + barLength / 2
        if (section === "right")
            return Math.max(Theming.barPadding, contentBottom - panelHeight - overshootBuffer)
        else if (section === "middle")
            return Math.max(Theming.barPadding, contentCenter - panelHeight / 2 - overshootBuffer)
        else
            return contentTop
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

    onRevealChanged: {
        revealProgress = reveal ? 1 : 0
    }

    onIslandRevealChanged: {
        islandRevealProgress = islandReveal ? 1 : 0
    }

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
    // Sized to stop exactly where contentArea starts (no overlap with widgets below).
    Item {
        id: topHoverArea

        visible: root.hoverZoneActive
        z: 9999
        x: root.isVertical ? (root.isRightBar ? (parent.width - width) : 0) : 0
        // Vertical: the top strip belongs to the top-centered island/dashboard;
        // start below it (adjacent, never overlapping) so top-edge hover never
        // reveals the side bar.
        y: root.isVertical ? (root.isIslandActive ? islandEdgeHoverArea.height : dashboardTopHoverArea.height) : (!root.isBottom ? 0 : (parent.height - height))
        // Decoupled from pad while hidden: a thin strip at the very screen edge
        // so the whole region isn't an accidental reveal trigger when float
        // margin is large. Once revealed, pad is added back so the zone bridges
        // the gap to the bar — the cursor can travel into the bar without the
        // gap collapsing reveal mid-travel.
        width: root.isVertical ? ((root.mergedWithFrame ? 0 : root.frameInset) + (root.reveal ? (root.isRightBar ? root.rightPad : root.leftPad) : 0) + Math.floor(Theming.barPadding / 2)) : parent.width
        height: root.isVertical ? (parent.height - y) : ((root.mergedWithFrame ? 0 : root.frameInset) + (root.reveal ? (root.isBottom ? root.bottomPad : root.topPad) : 0) + Math.floor(Theming.barPadding / 2))

        HoverHandler {
            id: topHoverZone
        }
    }

    // Buffer zone — prevents bar from collapsing if cursor drifts off bar buttons.
    Item {
        id: bottomHoverArea

        visible: root.hoverZoneActive && root.reveal
        z: 9999
        x: root.isVertical ? (root.isRightBar ? (contentArea.x - width) : (contentArea.x + contentArea.width)) : 0
        y: root.isVertical ? 0 : (!root.isBottom ? (contentArea.y + contentArea.height) : (contentArea.y - height))
        width: root.isVertical ? Theming.barHeight : parent.width // extra zone same size as bar
        height: root.isVertical ? parent.height : Theming.barHeight

        HoverHandler {
            id: bottomHoverZone
        }
    }

    // Hover bridge between the bar row and a floating island pushed away by
    // its edge margin: starts where bottomHoverArea ends (barHeight past the
    // bar row) and ends flush at the island edge — adjacent, zero overlap —
    // so auto-hide reveal survives the cursor travelling the gap.
    Item {
        id: islandHoverBridge

        readonly property real islandTopAbs: !root.isBottom ? (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((Theming.barHeight - Theming.islandHeight) / 2)) : (parent.height - (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((Theming.barHeight - Theming.islandHeight) / 2) + Theming.islandHeight))
        readonly property real islandBottomAbs: !root.isBottom ? (islandTopAbs + Theming.islandHeight) : (parent.height - (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((Theming.barHeight - Theming.islandHeight) / 2)))

        visible: root.hoverZoneActive && root.reveal && root.isIslandPill && !root.isVertical
        z: 9999
        y: !root.isBottom ? (contentArea.y + contentArea.height + Theming.barHeight) : islandBottomAbs
        anchors.left: parent.left
        anchors.right: parent.right
        height: !root.isBottom ? Math.max(0, islandTopAbs - (contentArea.y + contentArea.height + Theming.barHeight)) : Math.max(0, (contentArea.y - Theming.barHeight) - islandBottomAbs)

        HoverHandler {
            id: islandHoverZone
        }
    }

    // Top-edge trigger for the vertical island (dock bottomEdgeArea twin).
    // Grows on reveal down to the island bottom (expands, never shrinks, so
    // a stationary cursor stays hovered) — wider forgiveness to stay revealed.
    Item {
        id: islandEdgeHoverArea

        visible: root.islandHoverZoneActive && root.isVertical && root.isIslandActive
        z: 9999
        width: Math.min(parent.width, root.topEdgeHoverWidth)
        x: (parent.width - width) / 2
        y: 0
        // Centered DashHome-width strip so the island reveals from the same
        // top area as the dashboard, not from any top hover.
        height: (root.mergedWithFrame ? 0 : root.frameInset) + root.topPad + (root.islandReveal ? (dynamicIsland ? dynamicIsland.compactHeight : Theming.islandHeight) + 6 : 6)

        HoverHandler {
            id: islandTopHoverZone
        }
    }

    // Non-island vertical twin: hovering the top edge opens the dashboard
    // popout (EdgeAnchoredTop). Open-only on enter; it closes via outside
    // click like any popout, so there is no height flap on leave.
    Item {
        id: dashboardTopHoverArea

        visible: root.isVertical && !root.isIslandActive && !root.fullscreen && !MatusLockService.locked && !MatusLockService.lockPending
        z: 9999
        width: Math.min(parent.width, root.topEdgeHoverWidth)
        x: (parent.width - width) / 2
        y: 0
        height: (root.mergedWithFrame ? 0 : root.frameInset) + 6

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
    Item {
        id: contentArea

        z: 2
        visible: !root.effectiveAutoHide || root.reveal || root.revealProgress > 0
        x: root.isVertical ? (root.isRightBar ? (parent.width - width - ((root.mergedWithFrame ? 0 : root.frameInset) + root.rightPad + Math.floor(Theming.barPadding / 2))) : ((root.mergedWithFrame ? 0 : root.frameInset) + root.leftPad + Math.floor(Theming.barPadding / 2))) : ((parent.width - width) / 2)
        y: root.isVertical ? ((parent.height - height) / 2) : (!root.isBottom ? ((root.mergedWithFrame ? 0 : root.frameInset) + root.topPad + Math.floor(Theming.barPadding / 2)) : (parent.height - height - ((root.mergedWithFrame ? 0 : root.frameInset) + root.bottomPad + Math.floor(Theming.barPadding / 2))))
        width: root.isVertical ? Theming.barHeight : (root.isIsolated ? (root.width - 2 * (root.frameInset + root.islandSideMargin)) : (root.barWidth - 2 * Theming.barPadding))
        height: root.isVertical ? (root.isIsolated ? (root.height - 2 * (root.frameInset + root.islandSideMargin)) : (root.barLength - 2 * Theming.barPadding)) : Theming.barHeight

        // Hitboxes for isolated / island mode (consumed by ShellMask)
        Item {
            id: leftIslandHitbox

            visible: root.isIsolated && root.hasLeftSection
            x: root.isVertical ? -Math.floor(Theming.barPadding / 2) : 0
            y: root.isVertical ? 0 : -Math.floor(Theming.barPadding / 2)
            width: root.isVertical ? root.contentWidth : root.leftIslandWidth
            height: root.isVertical ? root.leftIslandHeight : root.contentHeight

            transform: Translate {
                x: root.isVertical ? root.revealTranslateX : root.orientationOffsetX
                y: root.isVertical ? root.orientationOffsetY : root.revealTranslateY
            }
        }

        Item {
            id: middleIslandHitbox

            visible: root.isIsolated && root.hasMiddleSection
            x: root.isVertical ? -Math.floor(Theming.barPadding / 2) : ((parent.width - width) / 2)
            y: root.isVertical ? ((parent.height - root.middleIslandHeight) / 2) : -Math.floor(Theming.barPadding / 2)
            width: root.isVertical ? root.contentWidth : root.middleIslandWidth
            height: root.isVertical ? root.middleIslandHeight : root.contentHeight

            transform: Translate {
                x: root.isVertical ? root.revealTranslateX : root.orientationOffsetX
                y: root.isVertical ? root.orientationOffsetY : root.revealTranslateY
            }
        }

        Item {
            id: rightIslandHitbox

            visible: root.isIsolated && root.hasRightSection
            x: root.isVertical ? -Math.floor(Theming.barPadding / 2) : (parent.width - width)
            y: root.isVertical ? (parent.height - root.rightIslandHeight) : -Math.floor(Theming.barPadding / 2)
            width: root.isVertical ? root.contentWidth : root.rightIslandWidth
            height: root.isVertical ? root.rightIslandHeight : root.contentHeight

            transform: Translate {
                x: root.isVertical ? root.revealTranslateX : root.orientationOffsetX
                y: root.isVertical ? root.orientationOffsetY : root.revealTranslateY
            }
        }

        // Slide layer — reveal axis tracks hide direction; the HoverHandler lives here so hover
        // follows the content mid-slide (bar-panels.md §7.3)
        Item {
            id: contentLayout

            x: root.isVertical ? (root.revealTranslateX + root.orientationOffsetX) : root.orientationOffsetX
            width: parent.width
            height: parent.height
            y: root.isVertical ? root.orientationOffsetY : root.revealTranslateY

            HoverHandler {
                id: contentHoverZone
            }

            MatusBarSection {
                id: leftSection

                bar: root
                sectionName: "left"
                layout: MatusConfig.bar.leftLayout
                vertical: root.isVertical
                x: root.isVertical ? ((parent.width - width) / 2) : ((root.isFloatIsolated || root.isConnectedIsolated) ? root.islandPadding : (root.isTransparent ? 0 : Theming.spacingMd))
                y: root.isVertical ? ((root.isFloatIsolated || root.isConnectedIsolated) ? root.islandPadding : (root.isTransparent ? 0 : Theming.spacingMd)) : ((parent.height - height) / 2)
            }

            MatusBarSection {
                id: middleSection

                bar: root
                // Vertical island anchors top-center, so the middle column stays.
                visible: !root.isIslandActive || root.isVertical
                sectionName: "middle"
                layout: MatusConfig.bar.middleLayout
                pinCenterWidget: true
                vertical: root.isVertical
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
            }

            MatusBarSection {
                id: rightSection

                bar: root
                sectionName: "right"
                layout: MatusConfig.bar.rightLayout
                vertical: root.isVertical
                x: root.isVertical ? ((parent.width - width) / 2) : (parent.width - width - ((root.isFloatIsolated || root.isConnectedIsolated) ? root.islandPadding : (root.isTransparent ? 0 : Theming.spacingMd)))
                y: root.isVertical ? (parent.height - height - ((root.isFloatIsolated || root.isConnectedIsolated) ? root.islandPadding : (root.isTransparent ? 0 : Theming.spacingMd))) : ((parent.height - height) / 2)
            }
        }
    }

    // Island input mask: root-level twin of the loader below, so the mask
    // rect equals the island rect by construction in every orientation.
    Item {
        id: dynamicIslandHitbox

        visible: root.isIslandActive
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.isVertical ? (root.isIslandNotch ? 0 : root.topPad) : (!root.isBottom ? (root.isIslandNotch ? 0 : (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((contentArea.height - (dynamicIsland ? dynamicIsland.compactHeight : Theming.islandHeight)) / 2))) : (parent.height - (dynamicIsland ? dynamicIsland.height : Theming.islandHeight) - (root.isIslandNotch ? 0 : (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((contentArea.height - (dynamicIsland ? dynamicIsland.compactHeight : Theming.islandHeight)) / 2)))))
        width: dynamicIsland ? (dynamicIsland.width > 0 ? dynamicIsland.width : dynamicIsland.currentWidth) : 0
        height: dynamicIsland ? (dynamicIsland.height > 0 ? dynamicIsland.height : dynamicIsland.currentHeight) : 0
        transform: Translate {
            x: root.isVertical ? 0 : root.orientationOffsetX
            y: (root.isVertical ? root.orientationOffsetY : 0) + root.islandRevealTranslateY
        }
    }

    // Dynamic Island: standalone surface element uncoupled from the middle bar section.
    // Loader-gated: the island subtree (dashboard grid, service Connections, shadow
    // layer) must not construct in float/connected modes where it can never show.
    Loader {
        id: dynamicIslandLoader

        active: root.isIslandActive
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.isVertical ? (root.isIslandNotch ? 0 : root.topPad) : (!root.isBottom ? (root.isIslandNotch ? 0 : (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((contentArea.height - (dynamicIsland ? dynamicIsland.compactHeight : Theming.islandHeight)) / 2))) : (parent.height - (dynamicIsland ? dynamicIsland.height : Theming.islandHeight) - (root.isIslandNotch ? 0 : (root.islandPad + Math.floor(Theming.barPadding / 2) + Math.round((contentArea.height - (dynamicIsland ? dynamicIsland.compactHeight : Theming.islandHeight)) / 2)))))
        z: 10

        sourceComponent: DynamicIsland {
            bar: root

            transform: Translate {
                x: root.isVertical ? 0 : root.orientationOffsetX
                y: (root.isVertical ? root.orientationOffsetY : 0) + root.islandRevealTranslateY
            }
        }
    }

    // dont reveal anim until the shell is ready
    Behavior on revealProgress {
        enabled: MatusOverlays.shellReady

        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    Behavior on islandRevealProgress {
        enabled: MatusOverlays.shellReady

        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }
}

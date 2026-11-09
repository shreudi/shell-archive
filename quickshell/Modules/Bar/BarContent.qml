pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Modules.Bar.Components
import qs.Modules.Bar.Hitboxes
import qs.Modules.Bar.Island
import qs.Modules.Bar.Widgets as BarWidgets // scanner anchor: `as` prevents MediaPlayer type shadowing (IGNORE UNUSED IMPORTS)

// Bar content rendered on matushell:shell for seamless blur with the frame ring.
// Single instance: gated to the primary screen by the Loader in UnifiedShell.
Item {
    id: root

    // --- Public API ---
    property var shellPanel: null
    property var screen: null

    readonly property alias geometry: geometry
    readonly property alias state: state
    readonly property alias hoverZones: hoverZones
    readonly property alias sectionHitboxes: sectionHitboxes
    readonly property alias dynamicIslandHitbox: dynamicIslandHitbox
    readonly property alias contentArea: contentArea
    readonly property alias dynamicIsland: dynamicIslandLoader.item

    // --- Local State ---
    readonly property bool dynamicIslandExpanded: dynamicIsland ? (dynamicIsland.isExpanded && !dynamicIsland.notifPopupActive) : false
    readonly property bool needsKeyboardFocus: geometry.isDynamicIslandActive && dynamicIsland && dynamicIsland.isExpanded && dynamicIsland.keyboardEngaged

    // --- Section Metrics ---
    readonly property real sectionIslandPadding: Theming.spacingMd
    readonly property real leftSectionWidth: leftSection ? leftSection.contentWidth : 0
    readonly property real middleSectionWidth: middleSection ? middleSection.contentWidth : 0
    readonly property real rightSectionWidth: rightSection ? rightSection.contentWidth : 0
    readonly property bool hasLeftSection: leftSectionWidth > 0
    readonly property bool hasMiddleSection: (!geometry.isDynamicIslandActive || geometry.orientation === 1) && middleSectionWidth > 0
    readonly property bool hasRightSection: rightSectionWidth > 0
    readonly property real leftSectionIslandWidth: hasLeftSection ? (leftSectionWidth + 2 * sectionIslandPadding) : 0
    readonly property real middleSectionIslandWidth: hasMiddleSection ? (middleSectionWidth + 2 * sectionIslandPadding) : 0
    readonly property real rightSectionIslandWidth: hasRightSection ? (rightSectionWidth + 2 * sectionIslandPadding) : 0
    // Vertical twins: island length along the bar (section contentHeight is the
    // length for vertical sections, the thickness for horizontal ones).
    readonly property real leftSectionIslandHeight: hasLeftSection ? (leftSection.contentHeight + 2 * sectionIslandPadding) : 0
    readonly property real middleSectionIslandHeight: hasMiddleSection ? (middleSection.contentHeight + 2 * sectionIslandPadding) : 0
    readonly property real rightSectionIslandHeight: hasRightSection ? (rightSection.contentHeight + 2 * sectionIslandPadding) : 0

    // --- Functions ---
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

    // Reveal and screen-state owner: feeds scalar hover inputs from the layout
    // tree and publishes the reveal decision back to consumers.
    BarState {
        id: state

        screen: root.screen
        geometry: geometry
        orientation: geometry.orientation
        edge: geometry.edge
        topHovered: hoverZones.topHovered
        contentHovered: contentHoverZone.hovered
        bottomHovered: hoverZones.bottomHovered
        dynamicIslandBridgeHovered: hoverZones.dynamicIslandBridgeHovered
        dynamicIslandHovered: root.dynamicIsland ? root.dynamicIsland.isHovered : false
        dynamicIslandTopHovered: hoverZones.dynamicIslandTopHovered
        dynamicIslandExpanded: root.dynamicIslandExpanded
        dynamicIsland: root.dynamicIsland
        thickness: geometry.thickness
        edgePadStart: geometry.padStart
        edgePadEnd: geometry.padEnd
        dynamicIslandFarEdge: geometry.dynamicIslandFarEdge
        isDynamicIslandPill: geometry.isDynamicIslandPill
        isDynamicIslandActive: geometry.isDynamicIslandActive
    }

    // Edge hover zones: top/bottom triggers, the floating-island bridge, and
    // the vertical top strips. Owns the hovered flags BarState reads.
    BarHoverZones {
        id: hoverZones

        geometry: geometry
        state: state
        contentArea: contentArea
        dynamicIsland: root.dynamicIsland
    }

    // Widget area — hosts the three layout sections (left / middle / right)
    // Projected rect: along is the bar length inset once by barPadding (or
    // the side margin when isolated); across is one barHeight inset from
    // the bar edge with the old floor/ceil half-padding split (§10).
    Item {
        id: contentArea

        readonly property real sideMargin: geometry.frameInset + geometry.sectionIslandSideMargin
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
        visible: !state.effectiveAutoHide || state.barReveal || state.revealProgress > 0
        x: contentRect.x
        y: contentRect.y
        width: contentRect.width
        height: contentRect.height

        // Isolated-section input hitboxes (consumed by ShellMask)
        BarSectionHitboxes {
            id: sectionHitboxes

            geometry: geometry
            state: state
            areaAlongSize: contentArea.alongSize
            leftAlongSize: root.geometry.orientation === 1 ? root.leftSectionIslandHeight : root.leftSectionIslandWidth
            middleAlongSize: root.geometry.orientation === 1 ? root.middleSectionIslandHeight : root.middleSectionIslandWidth
            rightAlongSize: root.geometry.orientation === 1 ? root.rightSectionIslandHeight : root.rightSectionIslandWidth
            hasLeft: root.hasLeftSection
            hasMiddle: root.hasMiddleSection
            hasRight: root.hasRightSection
        }

        // Slide layer — reveal axis tracks hide direction; the HoverHandler lives here so hover
        // follows the content mid-slide (bar-panels.md §7.3). Offset by the
        // reveal distance across the bar and the flip slide along it.
        Item {
            id: contentLayout

            readonly property real slideAlongOffset: geometry.orientation === 1 ? state.orientationOffsetY : state.orientationOffsetX
            readonly property real slideAcrossOffset: geometry.orientation === 1 ? state.revealTranslateX : state.revealTranslateY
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

                readonly property real sectionPad: (geometry.isFloatIsolated || geometry.isConnectedIsolated) ? root.sectionIslandPadding : (geometry.isTransparent ? 0 : Theming.spacingMd)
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
                visible: !geometry.isDynamicIslandActive || geometry.orientation === 1
                sectionName: "middle"
                layout: MatusConfig.bar.middleLayout
                pinCenterWidget: true
                orientation: geometry.orientation
                x: sectionRect.x
                y: sectionRect.y
            }

            MatusBarSection {
                id: rightSection

                readonly property real sectionPad: (geometry.isFloatIsolated || geometry.isConnectedIsolated) ? root.sectionIslandPadding : (geometry.isTransparent ? 0 : Theming.spacingMd)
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

    // Dynamic-island input mask and expanded click-outside catcher
    BarDynamicIslandHitbox {
        id: dynamicIslandHitbox

        geometry: geometry
        state: state
        contentArea: contentArea
        dynamicIsland: root.dynamicIsland
        expanded: root.dynamicIslandExpanded
    }

    // Dynamic Island: standalone surface element uncoupled from the middle bar section.
    // Loader-gated: the island subtree (dashboard grid, service Connections, shadow
    // layer) must not construct in float/connected modes where it can never show.
    Loader {
        id: dynamicIslandLoader

        active: geometry.isDynamicIslandActive
        // Declarative centering (Qt anchor pass), not manual recomputation on
        // the live animated width because it causes jitter when the island width changes mid-animation.
        anchors.horizontalCenter: parent.horizontalCenter
        y: dynamicIslandHitbox.hitboxRect.y
        z: 10

        sourceComponent: DynamicIsland {
            bar: root

            transform: Translate {
                x: dynamicIslandHitbox.offsetDelta.x
                y: dynamicIslandHitbox.offsetDelta.y
            }
        }
    }
}

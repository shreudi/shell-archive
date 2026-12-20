pragma ComponentBehavior: Bound

import "../../Components/Animations/BlobJelly.js" as BlobJelly
import QtQuick
import qs.Core
import qs.Services
import qs.Modules.Bar.Components
import qs.Modules.Bar.Hitboxes as BarHitboxes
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
    property var deforms: null

    // Mask item consumed by ShellMask: null while the bar is hidden or split
    // into per-island hitboxes. Active-time predicates live beside the state
    // they read (here and in the Hitboxes/ owners), not in ShellMask.
    readonly property Item contentMaskItem: (!state.effectiveAutoHide || state.barReveal) && !geometry.isIsolated ? contentArea : null

    // --- Local State ---
    readonly property bool dynamicIslandExpanded: dynamicIsland ? (dynamicIsland.isExpanded && !dynamicIsland.notifPopupActive) : false
    readonly property bool needsKeyboardFocus: geometry.isDynamicIslandActive && dynamicIsland && dynamicIsland.isExpanded && dynamicIsland.keyboardEngaged

    // --- Section Metrics ---
    readonly property real sectionIslandPadding: Theming.spacingMd
    readonly property bool hasLeftSection: leftSection ? leftSection.contentWidth > 0 : false
    readonly property bool hasMiddleSection: (!geometry.isDynamicIslandActive || geometry.isVertical) && (middleSection ? middleSection.contentWidth > 0 : false)
    readonly property bool hasRightSection: rightSection ? rightSection.contentWidth > 0 : false
    // Along-bar island length: section contentHeight is the length for vertical
    // sections, contentWidth for horizontal ones.
    readonly property real leftSectionAlongSize: hasLeftSection ? ((geometry.isVertical ? leftSection.contentHeight : leftSection.contentWidth) + 2 * sectionIslandPadding) : 0
    readonly property real middleSectionAlongSize: hasMiddleSection ? ((geometry.isVertical ? middleSection.contentHeight : middleSection.contentWidth) + 2 * sectionIslandPadding) : 0
    readonly property real rightSectionAlongSize: hasRightSection ? ((geometry.isVertical ? rightSection.contentHeight : rightSection.contentWidth) + 2 * sectionIslandPadding) : 0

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
        topHovered: hoverZones.topHovered
        contentHovered: contentHoverZone.hovered
        bottomHovered: hoverZones.bottomHovered
        dynamicIslandBridgeHovered: hoverZones.dynamicIslandBridgeHovered
        dynamicIslandHovered: root.dynamicIsland ? root.dynamicIsland.isHovered : false
        dynamicIslandTopHovered: hoverZones.dynamicIslandTopHovered
        dynamicIslandExpanded: root.dynamicIslandExpanded
        dynamicIsland: root.dynamicIsland
    }

    // Edge hover zones: top/bottom triggers, the floating-island bridge, and
    // the vertical top strips. Owns the hovered flags BarState reads.
    BarHitboxes.BarHoverZones {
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
        readonly property real windowAlong: geometry.isVertical ? geometry.windowHeight : geometry.windowWidth
        readonly property real alongPos: geometry.isIsolated ? sideMargin : ((geometry.isVertical ? geometry.barRect.y : geometry.barRect.x) + Theming.barPadding)
        readonly property real acrossPos: geometry.startPos + (geometry.edge === BarGeometry.Edge.Start ? Math.floor(Theming.barPadding / 2) : (Theming.barPadding - Math.floor(Theming.barPadding / 2)))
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
        BarHitboxes.BarSectionHitboxes {
            id: sectionHitboxes

            geometry: geometry
            state: state
            areaAlongSize: contentArea.alongSize
            leftAlongSize: root.leftSectionAlongSize
            middleAlongSize: root.middleSectionAlongSize
            rightAlongSize: root.rightSectionAlongSize
            hasLeft: root.hasLeftSection
            hasMiddle: root.hasMiddleSection
            hasRight: root.hasRightSection
        }

        // Slide layer — reveal axis tracks hide direction; the HoverHandler lives here so hover
        // follows the content mid-slide (bar-panels.md §7.3). Offset by the
        // reveal distance across the bar and the flip slide along it.
        Item {
            id: contentLayout

            readonly property var slideRect: geometry.project({
                alongPos: state.alongOffset,
                acrossPos: state.acrossOffset,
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
                readonly property real sectionAlongSize: geometry.isVertical ? height : width
                readonly property real sectionAcrossSize: geometry.isVertical ? width : height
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
                transform: Matrix4x4 {
                    matrix: BlobJelly.deform(root.deforms, "barLeft")
                }
            }

            MatusBarSection {
                id: middleSection

                readonly property real sectionAlongSize: geometry.isVertical ? height : width
                readonly property real sectionAcrossSize: geometry.isVertical ? width : height
                readonly property var sectionRect: geometry.project({
                    alongPos: (contentArea.alongSize - sectionAlongSize) / 2,
                    acrossPos: (Theming.barHeight - sectionAcrossSize) / 2,
                    alongSize: sectionAlongSize,
                    acrossSize: sectionAcrossSize
                })

                bar: root
                // Vertical island anchors top-center, so the middle column stays.
                visible: !geometry.isDynamicIslandActive || geometry.isVertical
                sectionName: "middle"
                layout: MatusConfig.bar.middleLayout
                centeredWidget: MatusConfig.bar.middleCenteredWidget
                orientation: geometry.orientation
                x: sectionRect.x
                y: sectionRect.y
                transform: Matrix4x4 {
                    matrix: BlobJelly.deform(root.deforms, "barMiddle")
                }
            }

            MatusBarSection {
                id: rightSection

                readonly property real sectionPad: (geometry.isFloatIsolated || geometry.isConnectedIsolated) ? root.sectionIslandPadding : (geometry.isTransparent ? 0 : Theming.spacingMd)
                readonly property real sectionAlongSize: geometry.isVertical ? height : width
                readonly property real sectionAcrossSize: geometry.isVertical ? width : height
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
                transform: Matrix4x4 {
                    matrix: BlobJelly.deform(root.deforms, "barRight")
                }
            }
        }
    }

    // Dynamic-island input mask and expanded click-outside catcher
    BarHitboxes.BarDynamicIslandHitbox {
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
            deforms: root.deforms

            transform: Translate {
                x: dynamicIslandHitbox.offsetDelta.x
                y: dynamicIslandHitbox.offsetDelta.y
            }
        }
    }
}

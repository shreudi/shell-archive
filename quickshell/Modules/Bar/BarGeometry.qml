pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Single geometry source for the status bar. Reads MatusConfig.bar.position
// once and derives Orientation/Edge, along/across sizes and positions,
// section anchors, and a screen rect projector. Consumers speak along/across
// only and call project()/offsetDelta() instead of branching on isVertical.
// Do not add visual children, hover logic, or activePopups handling here.
Item {
    id: root

    // --- Public API ---
    enum Orientation {
        Horizontal,
        Vertical
    }
    enum Edge {
        Start,
        End
    }

    property real windowWidth: 0
    property real windowHeight: 0

    // --- Orientation ---
    readonly property int orientation: (MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal
    readonly property int edge: (MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? BarGeometry.Edge.End : BarGeometry.Edge.Start
    // Boolean projection of orientation; canonical vertical test (edge tests use Edge.Start/End).
    readonly property bool isVertical: orientation === BarGeometry.Orientation.Vertical
    readonly property bool isTop: !isVertical && edge === BarGeometry.Edge.Start
    readonly property bool isBottom: !isVertical && edge === BarGeometry.Edge.End
    readonly property bool isLeft: isVertical && edge === BarGeometry.Edge.Start
    readonly property bool isRight: isVertical && edge === BarGeometry.Edge.End

    // --- Mode ---
    readonly property bool isTransparent: MatusConfig.bar.mode === "transparent"
    readonly property bool isFloat: MatusConfig.bar.mode === "float"
    readonly property bool isFloatFree: isFloat && MatusConfig.bar.floatStyle !== "isolated"
    readonly property bool isFloatIsolated: isFloat && MatusConfig.bar.floatStyle === "isolated"
    readonly property bool isWaterdrop: MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "waterdrop"
    readonly property bool isHugging: MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "hugging"
    readonly property bool isConnectedIsolated: MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "isolated"
    readonly property bool isIsolated: isFloatIsolated || isConnectedIsolated || isTransparent
    readonly property bool isDynamicIslandActive: (isVertical || isIsolated) && MatusConfig.bar.island.enabled
    readonly property bool isDynamicIslandNotch: isDynamicIslandActive && (isConnectedIsolated || (isVertical && MatusConfig.bar.mode === "connected") || MatusConfig.bar.islandStyle === "notch")
    readonly property bool isDynamicIslandPill: isDynamicIslandActive && !isDynamicIslandNotch

    // --- Sizes ---
    readonly property real thickness: Theming.barHeight + Theming.barPadding
    readonly property int frameInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property bool mergedWithFrame: (isHugging || isWaterdrop || isConnectedIsolated) && frameInset > 0
    readonly property real length: isHugging ? ((isVertical ? windowHeight : windowWidth) - 2 * frameInset) : (((isVertical ? windowHeight : windowWidth) - 2 * frameInset) * MatusConfig.bar.width / 100)

    // --- Pads (across axis only, except padAlong which is the along-axis gap for vertical islands) ---
    readonly property real padStart: (edge === BarGeometry.Edge.Start && (isFloat || isTransparent || isDynamicIslandPill)) ? MatusConfig.bar.floatEdgeMargin : 0
    readonly property real padEnd: (edge === BarGeometry.Edge.End && (isFloat || isTransparent || isDynamicIslandPill)) ? MatusConfig.bar.floatEdgeMargin : 0
    // Along-axis gap so left/right vertical islands sit the same distance from the top bezel.
    readonly property real padAlong: (isFloat || isTransparent || isDynamicIslandPill) ? MatusConfig.bar.floatEdgeMargin : 0

    // --- Across positions of the bar's content edges (screen coordinates) ---
    readonly property real startPos: edge === BarGeometry.Edge.Start ? ((mergedWithFrame ? 0 : frameInset) + padStart) : ((isVertical ? windowWidth : windowHeight) - ((mergedWithFrame ? 0 : frameInset) + padEnd + thickness))
    readonly property real endPos: edge === BarGeometry.Edge.Start ? (startPos + thickness) : ((isVertical ? windowWidth : windowHeight) - ((mergedWithFrame ? 0 : frameInset) + padEnd))

    // --- Island side geometry (isolated layout) ---
    readonly property real sectionIslandSideMargin: isConnectedIsolated ? 0 : MatusConfig.bar.floatSideMargin
    readonly property real dynamicIslandPad: isDynamicIslandPill ? MatusConfig.bar.island.edgeMargin : 0

    // Island far edge: distance from the active screen edge to the island's
    // far edge. Single source for clearance, reservation, and hide distance —
    // consumer clearance Ys derive from it so the two orientations can't drift.
    // Vertical islands anchor top-center (padAlong + compactHeight, mirroring
    // DynamicIsland.compactHeight), so that branch must not reuse the
    // horizontal bar-row-centering expression, which only matched at defaults.
    readonly property real dynamicIslandFarEdge: isVertical ? ((isDynamicIslandNotch ? 0 : padAlong) + (isDynamicIslandNotch ? (Theming.islandHeight + Math.round(4 * Theming.paddingMultiplier)) : Theming.islandHeight)) : ((mergedWithFrame ? 0 : frameInset) + dynamicIslandPad + Math.floor(Theming.barPadding / 2) + (Theming.barHeight + Theming.islandHeight) / 2)
    readonly property int reservationZone: MatusConfig.bar.autoHide !== "off" ? -1 : (isVertical ? ((mergedWithFrame ? 0 : frameInset) + thickness + (edge === BarGeometry.Edge.End ? padEnd : padStart)) : Math.max(((mergedWithFrame ? 0 : frameInset) + thickness + ((edge === BarGeometry.Edge.End) ? padEnd : padStart)), isDynamicIslandPill ? Math.round(dynamicIslandFarEdge) : 0))

    // The bar's own rect in along/across space. Bar length runs along the bar;
    // thickness runs across it. Along position is centered unless hugging.
    readonly property var barRect: project({
        alongPos: !isHugging ? (((isVertical ? windowHeight : windowWidth) - length) / 2) : frameInset,
        acrossPos: startPos,
        alongSize: length,
        acrossSize: thickness
    })

    // --- Functions ---
    // Along-axis anchor for a bar section; replaces getSectionAnchorX/Y.
    function anchorFor(section, size, overshootBuffer) {
        const windowAlong = isVertical ? windowHeight : windowWidth
        if (isIsolated) {
            const sideMargin = frameInset + sectionIslandSideMargin
            if (section === "right")
                return Math.max(Theming.barPadding, (windowAlong - sideMargin) - size - overshootBuffer)
            if (section === "middle")
                return Math.max(Theming.barPadding, (windowAlong - size) / 2 - overshootBuffer)
            return sideMargin
        }
        const barStart = !isHugging ? ((windowAlong - length) / 2) : frameInset
        const contentStart = barStart + Theming.barPadding
        const contentEnd = barStart + length - Theming.barPadding
        const contentCenter = barStart + length / 2
        if (section === "right")
            return Math.max(Theming.barPadding, contentEnd - size - overshootBuffer)
        if (section === "middle")
            return Math.max(Theming.barPadding, contentCenter - size / 2 - overshootBuffer)
        return contentStart
    }

    // Map an along/across rect to screen coords ({alongPos, acrossPos, alongSize, acrossSize}).
    function project(rect) {
        if (isVertical)
            return Qt.rect(rect.acrossPos, rect.alongPos, rect.acrossSize, rect.alongSize)
        return Qt.rect(rect.alongPos, rect.acrossPos, rect.alongSize, rect.acrossSize)
    }

    // Zero-size projected rect for hide/flip translates (silhouette offsetDelta).
    function offsetDelta(alongPos, acrossPos) {
        return project({
            alongPos: alongPos,
            acrossPos: acrossPos,
            alongSize: 0,
            acrossSize: 0
        })
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Single geometry source for the status bar. Reads MatusConfig.bar.position
// once and derives Orientation/Edge, along/across sizes and positions,
// section anchors, and a screen rect projector. Consumers speak along/across
// only and call project() instead of branching on isVertical/isBottom.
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
    // Deprecated: use orientation/edge. Kept for internal reuse until Phase 7 deletes them.
    readonly property bool isVertical: orientation === BarGeometry.Orientation.Vertical
    readonly property bool isBottom: MatusConfig.bar.position === "bottom"
    readonly property bool isLeftBar: MatusConfig.bar.position === "left"
    readonly property bool isRightBar: MatusConfig.bar.position === "right"

    // --- Mode ---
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

    // --- Sizes ---
    readonly property real thickness: Theming.barHeight + Theming.barPadding
    readonly property int frameInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property bool mergedWithFrame: (isHugging || isWaterdrop || isConnectedIsolated) && frameInset > 0
    readonly property real length: isHugging ? ((isVertical ? windowHeight : windowWidth) - 2 * frameInset) : (((isVertical ? windowHeight : windowWidth) - 2 * frameInset) * MatusConfig.bar.width / 100)

    // --- Pads (across axis only) ---
    readonly property real padStart: (edge === BarGeometry.Edge.Start && (isFloat || isTransparent || isIslandPill)) ? MatusConfig.bar.floatEdgeMargin : 0
    readonly property real padEnd: (edge === BarGeometry.Edge.End && (isFloat || isTransparent || isIslandPill)) ? MatusConfig.bar.floatEdgeMargin : 0

    // --- Across positions of the bar's content edges (screen coordinates) ---
    readonly property real startPos: edge === BarGeometry.Edge.Start ? ((mergedWithFrame ? 0 : frameInset) + padStart) : ((isVertical ? windowWidth : windowHeight) - ((mergedWithFrame ? 0 : frameInset) + padEnd + thickness))
    readonly property real endPos: edge === BarGeometry.Edge.Start ? (startPos + thickness) : ((isVertical ? windowWidth : windowHeight) - ((mergedWithFrame ? 0 : frameInset) + padEnd))

    // --- Island side geometry (isolated layout) ---
    readonly property real islandSideMargin: isConnectedIsolated ? 0 : MatusConfig.bar.floatSideMargin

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
            const sideMargin = frameInset + islandSideMargin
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

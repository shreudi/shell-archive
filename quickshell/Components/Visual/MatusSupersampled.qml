pragma ComponentBehavior: Bound

import QtQuick

// Supersampling wrapper for raster/vector content (Canvas, dials, morphing shapes)
// Expands internal layout by renderScale and counter-scales back to natural size.
Item {
    id: root

    // --- Public API ---
    property real renderScale: 1.0

    default property alias content: holder.data

    // --- Layout & Geometry ---
    readonly property real effectiveScale: Math.max(1.0, Math.min(3.0, root.renderScale))

    implicitWidth: holder.children.length > 0 ? holder.children[0].implicitWidth : 0
    implicitHeight: holder.children.length > 0 ? holder.children[0].implicitHeight : 0

    // High-resolution rendering container counter-scaled to maintain visual layout bounds
    Item {
        id: holder

        width: root.width * root.effectiveScale
        height: root.height * root.effectiveScale
        transformOrigin: Item.TopLeft
        scale: 1.0 / root.effectiveScale
    }
}

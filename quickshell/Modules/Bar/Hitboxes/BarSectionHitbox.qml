pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// One isolated bar-section hitbox: a barHeight-thick rect nudged half a
// padding across so the mask covers the capsule edge. Reveal slides across,
// flip slides along. Consumed by ShellMask via BarSectionHitboxes.
Item {
    id: root

    // --- Public API ---
    property var geometry: null
    property var state: null
    property real alongPos: 0
    property real alongSize: 0
    property bool available: false

    // --- Layout & Geometry ---
    readonly property var hitboxRect: geometry.project({
        alongPos: alongPos,
        acrossPos: -Math.floor(Theming.barPadding / 2),
        alongSize: alongSize,
        acrossSize: geometry.thickness
    })
    readonly property real alongOffset: geometry.orientation === 1 ? state.orientationOffsetY : state.orientationOffsetX
    readonly property real acrossOffset: geometry.orientation === 1 ? state.revealTranslateX : state.revealTranslateY
    readonly property var offsetDelta: geometry.offsetDelta(alongOffset, acrossOffset)

    visible: geometry.isIsolated && available
    x: hitboxRect.x
    y: hitboxRect.y
    width: hitboxRect.width
    height: hitboxRect.height

    transform: Translate {
        x: root.offsetDelta.x
        y: root.offsetDelta.y
    }
}

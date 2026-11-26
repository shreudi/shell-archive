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
    readonly property var offsetDelta: geometry.offsetDelta(state.alongOffset, state.acrossOffset)

    visible: geometry.isIsolated && available
    // Reveal offset baked into x/y, NOT transform: Translate — Quickshell's mask
    // Region only tracks item x/y/w/h, so a transform move never rebuilds the
    // input region (revealed bar stays unclickable until another region flips).
    x: hitboxRect.x + root.offsetDelta.x
    y: hitboxRect.y + root.offsetDelta.y
    width: hitboxRect.width
    height: hitboxRect.height
}

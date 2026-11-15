pragma ComponentBehavior: Bound

import QtQuick

// Directional dissolve clip layer used while a tile morphs between sizes.
// The gesture owns progress; no Behavior may chase its per-frame values.
// Ported from ii-p3drovfx's QuickToggleMorphLayer.
Item {
    id: root

    // --- Public API ---
    property real reveal: 1
    property real directionX: 0
    property real directionY: 1
    property real travel: 12
    property bool entering: false

    opacity: Math.max(0, Math.min(1, reveal))
    visible: opacity > 0.001
    enabled: opacity > 0.95

    transform: Translate {
        x: root.directionX * root.travel * (1 - root.opacity) * (root.entering ? -1 : 1)
        y: root.directionY * root.travel * (1 - root.opacity) * (root.entering ? -1 : 1)
    }
}

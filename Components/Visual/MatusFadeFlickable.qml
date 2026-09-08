pragma ComponentBehavior: Bound

import QtQuick

// Vertical scrollable Flickable with top and bottom edge-fading masks.
// Self-masking: layer.enabled is permanently true to feed the MultiEffect mask.
Flickable {
    id: root

    // --- Public API ---
    property bool fadeTop: true
    property bool fadeBottom: true

    // --- Bindings ---
    flickableDirection: Flickable.VerticalFlick
    clip: true
    layer.enabled: true
    layer.effect: MatusFadeEffect {
        view: root
        fadeTop: root.fadeTop
        fadeBottom: root.fadeBottom
    }
}

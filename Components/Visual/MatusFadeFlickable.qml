pragma ComponentBehavior: Bound

import QtQuick

// Vertical or horizontal scrollable Flickable with edge-fading masks.
// Self-masking: layer.enabled is permanently true to feed the MultiEffect mask.
Flickable {
    id: root

    // --- Public API ---
    property int orientation: flickableDirection === Flickable.HorizontalFlick ? Qt.Horizontal : Qt.Vertical
    property bool fadeTop: true
    property bool fadeBottom: true
    property bool fadeLeft: true
    property bool fadeRight: true

    // --- Bindings ---
    flickableDirection: Flickable.VerticalFlick
    clip: true
    layer.enabled: true
    layer.effect: MatusFadeEffect {
        view: root
        orientation: root.orientation
        fadeTop: root.fadeTop
        fadeBottom: root.fadeBottom
        fadeLeft: root.fadeLeft
        fadeRight: root.fadeRight
    }
}

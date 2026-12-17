pragma ComponentBehavior: Bound

import QtQuick

// Vertical or horizontal scrollable Flickable with edge-fading masks.
// Self-masking: layer.enabled is gated on visibility and overflow so non-overflowing
// or hidden views allocate 0 FBOs.
Flickable {
    id: root

    // --- Public API ---
    property int orientation: flickableDirection === Flickable.HorizontalFlick ? Qt.Horizontal : Qt.Vertical
    property bool fadeEnabled: true
    property bool fadeTop: true
    property bool fadeBottom: true
    property bool fadeLeft: true
    property bool fadeRight: true

    // --- Bindings ---
    flickableDirection: Flickable.VerticalFlick
    clip: true
    layer.enabled: root.fadeEnabled && visible && (root.orientation === Qt.Horizontal ? contentWidth > width : contentHeight > height)
    layer.effect: MatusFadeEffect {
        view: root
        orientation: root.orientation
        fadeTop: root.fadeTop
        fadeBottom: root.fadeBottom
        fadeLeft: root.fadeLeft
        fadeRight: root.fadeRight
    }
}

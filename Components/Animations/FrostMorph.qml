import QtQuick
import QtQuick.Effects

// morph frost: blurs the item's content while its morph/crossfade
// clock is mid-flight and sharpens it at settle, so state swaps hide under the
// frost instead of hard-cutting. Wrap the morphing container with this and
// feed it its transition clock
Item {
    id: root

    // --- Public API ---
    // Transition clock: 1 = settled (sharp, layer off), 0 = fully frosted.
    // Overshoot past either end is clamped.
    property real progress: 1
    property int blurMax: 24

    // Layer gated to the transition window only
    layer.enabled: root.progress < 0.999
    layer.smooth: true
    layer.effect: MultiEffect {
        blurEnabled: true
        blurMax: root.blurMax
        blur: 1 - Math.max(0, Math.min(1, root.progress))
    }
}

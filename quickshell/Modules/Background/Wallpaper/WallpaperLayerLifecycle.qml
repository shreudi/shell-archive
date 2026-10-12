pragma ComponentBehavior: Bound

import QtQuick

// Shared transition + retirement lifecycle for wallpaper layers (still and
// live): entrance crossfade, exit fade-to-destroy, superseded-layer teardown.
// Timings are hardcoded — unique to the wallpaper crossfade, intentionally
// not tokenized.
Item {
    id: lifecycle

    // --- Public API ---
    // Target contract: opacity, scale, startScale (not "layer" — FINAL Item property)
    required property var target
    required property var host

    // True while an ephemeral carousel/picker preview covers the target layer
    readonly property bool covered: Boolean(host && host.appliedLayer === target && host.previewActive)

    function enter() {
        enterAnim.restart();
    }

    function fadeOutAndDestroy() {
        enterAnim.stop();
        exitAnim.restart();
    }

    // Superseded layer: linger until the newest layer's entrance completes; safety timer for stalls.
    Timer {
        running: !lifecycle.covered && lifecycle.host.currentLayer !== null && lifecycle.host.currentLayer !== lifecycle.target && lifecycle.host.currentLayer.layerReady === true
        interval: 750
        onTriggered: lifecycle.target.destroy()
    }

    Timer {
        running: !lifecycle.covered && lifecycle.host.currentLayer !== null && lifecycle.host.currentLayer !== lifecycle.target
        interval: 6000
        onTriggered: lifecycle.target.destroy()
    }

    ParallelAnimation {
        id: enterAnim

        NumberAnimation {
            target: lifecycle.target
            property: "opacity"
            from: 0
            to: 1
            duration: 500
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: lifecycle.target
            property: "scale"
            from: lifecycle.target.startScale
            to: 1.0
            duration: 700
            easing.type: Easing.OutExpo
        }
    }

    NumberAnimation {
        id: exitAnim

        target: lifecycle.target
        property: "opacity"
        to: 0
        duration: 350
        easing.type: Easing.OutCubic
        onFinished: lifecycle.target.destroy()
    }
}

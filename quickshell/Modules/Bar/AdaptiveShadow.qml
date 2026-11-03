pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

// Adaptive contrast scrim behind island bars (macOS menu-bar style soft
// gradient), driven by bar.adaptiveShadow / bar.shadowStrength.
// Ignored from blur rule
PanelWindow {
    id: root

    // --- Public API ---
    property var bar: null

    // --- Local State ---
    readonly property bool isBottom: bar ? bar.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property real shadowFactor: Math.max(0, Math.min(100, MatusConfig.bar.shadowStrength ?? 85)) / 100.0
    readonly property int pad: bar ? (isBottom ? bar.bottomPad : bar.topPad) : 0
    readonly property bool fullscreenDisabled: MatusState.disableShellOnFullscreen && (bar ? bar.fullscreen : false)

    visible: true
    screen: bar && bar.screen ? bar.screen : null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // Top layer: above the wallpaper (Background), below the Overlay-layer shell.
    WlrLayershell.namespace: "matushell:adaptiveshadow"
    WlrLayershell.layer: WlrLayer.Top
    anchors.top: !root.isBottom
    anchors.bottom: root.isBottom
    anchors.left: true
    anchors.right: true
    implicitHeight: Math.round(Math.max(Theming.barHeight, Theming.islandHeight) + root.pad + 48 * Theming.paddingMultiplier)

    // Purely visual: empty input region, everything passes through.
    mask: Region {
        item: null
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        height: parent.height
        opacity: (root.bar && MatusOverlays.shellReady && !root.fullscreenDisabled) ? root.bar.revealProgress : 0
        visible: opacity > 0.001

        transform: Translate {
            y: root.bar ? root.bar.revealTranslateY : 0
        }

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.isBottom ? "transparent" : Theming.withAlpha(Theming.surfaceContainerLowest, 1.0 * root.shadowFactor)
            }
            GradientStop {
                position: 0.25
                color: root.isBottom ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.03 * root.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.70 * root.shadowFactor)
            }
            GradientStop {
                position: 0.50
                color: root.isBottom ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.12 * root.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.35 * root.shadowFactor)
            }
            GradientStop {
                position: 0.72
                color: root.isBottom ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.35 * root.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.12 * root.shadowFactor)
            }
            GradientStop {
                position: 0.88
                color: root.isBottom ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.70 * root.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.03 * root.shadowFactor)
            }
            GradientStop {
                position: 1.0
                color: root.isBottom ? Theming.withAlpha(Theming.surfaceContainerLowest, 1.0 * root.shadowFactor) : "transparent"
            }
        }
    }
}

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
    // Bar edge as geometry ints; MatusConfig fallback covers the null-bar startup edge.
    readonly property int barOrientation: bar && bar.geometry ? bar.geometry.orientation : ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? 1 : 0)
    readonly property int barEdge: bar && bar.geometry ? bar.geometry.edge : ((MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? 1 : 0)
    readonly property real shadowFactor: Math.max(0, Math.min(100, MatusConfig.bar.shadowStrength ?? 85)) / 100.0
    readonly property int pad: bar ? (root.barOrientation === 1 ? (root.barEdge === 0 ? bar.geometry.padStart : bar.geometry.padEnd) : (root.barEdge === 1 ? bar.geometry.padEnd : bar.geometry.padStart)) : 0
    readonly property bool fullscreenDisabled: MatusState.disableShellOnFullscreen && (bar ? bar.state.fullscreen : false)
    readonly property bool strongAtStart: root.barEdge === 0

    visible: true
    screen: bar && bar.screen ? bar.screen : null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // Top layer: above the wallpaper (Background), below the Overlay-layer shell.
    WlrLayershell.namespace: "matushell:adaptiveshadow"
    WlrLayershell.layer: WlrLayer.Top
    anchors.top: root.barOrientation === 1 || !(root.barOrientation === 0 && root.barEdge === 1)
    anchors.bottom: root.barOrientation === 1 || (root.barOrientation === 0 && root.barEdge === 1)
    anchors.left: root.barOrientation !== 1 || root.barEdge === 0
    anchors.right: root.barOrientation !== 1 || root.barEdge === 1
    implicitWidth: root.barOrientation === 1 ? Math.round(Math.max(Theming.barHeight, Theming.islandHeight) + root.pad + 48 * Theming.paddingMultiplier) : 0
    implicitHeight: root.barOrientation === 1 ? 0 : Math.round(Math.max(Theming.barHeight, Theming.islandHeight) + root.pad + 48 * Theming.paddingMultiplier)

    // Purely visual: empty input region, everything passes through.
    mask: Region {
        item: null
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        opacity: (root.bar && MatusOverlays.shellReady && !root.fullscreenDisabled) ? root.bar.state.revealProgress : 0
        visible: opacity > 0.001

        transform: Translate {
            x: root.barOrientation === 1 ? (root.bar ? root.bar.state.revealTranslateX : 0) : 0
            y: root.barOrientation === 1 ? 0 : (root.bar ? root.bar.state.revealTranslateY : 0)
        }

        gradient: Gradient {
            orientation: root.barOrientation === 1 ? Gradient.Horizontal : Gradient.Vertical

            GradientStop {
                position: 0.0
                color: !root.strongAtStart ? "transparent" : Theming.withAlpha(Theming.surfaceContainerLowest, 1.0 * root.shadowFactor)
            }
            GradientStop {
                position: 0.25
                color: !root.strongAtStart ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.03 * root.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.70 * root.shadowFactor)
            }
            GradientStop {
                position: 0.50
                color: !root.strongAtStart ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.12 * root.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.35 * root.shadowFactor)
            }
            GradientStop {
                position: 0.72
                color: !root.strongAtStart ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.35 * root.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.12 * root.shadowFactor)
            }
            GradientStop {
                position: 0.88
                color: !root.strongAtStart ? Theming.withAlpha(Theming.surfaceContainerLowest, 0.70 * root.shadowFactor) : Theming.withAlpha(Theming.surfaceContainerLowest, 0.03 * root.shadowFactor)
            }
            GradientStop {
                position: 1.0
                color: !root.strongAtStart ? Theming.withAlpha(Theming.surfaceContainerLowest, 1.0 * root.shadowFactor) : "transparent"
            }
        }
    }
}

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
    readonly property bool isVertical: bar ? bar.isVertical : (MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right")
    readonly property bool isLeftBar: bar ? bar.isLeftBar : (MatusConfig.bar.position === "left")
    readonly property real shadowFactor: Math.max(0, Math.min(100, MatusConfig.bar.shadowStrength ?? 85)) / 100.0
    readonly property int pad: bar ? (isVertical ? (isLeftBar ? bar.leftPad : bar.rightPad) : (isBottom ? bar.bottomPad : bar.topPad)) : 0
    readonly property bool fullscreenDisabled: MatusState.disableShellOnFullscreen && (bar ? bar.fullscreen : false)
    readonly property bool strongAtStart: isVertical ? isLeftBar : !isBottom

    visible: true
    screen: bar && bar.screen ? bar.screen : null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // Top layer: above the wallpaper (Background), below the Overlay-layer shell.
    WlrLayershell.namespace: "matushell:adaptiveshadow"
    WlrLayershell.layer: WlrLayer.Top
    anchors.top: root.isVertical || !root.isBottom
    anchors.bottom: root.isVertical || root.isBottom
    anchors.left: !root.isVertical ? true : root.isLeftBar
    anchors.right: !root.isVertical ? true : !root.isLeftBar
    implicitWidth: root.isVertical ? Math.round(Math.max(Theming.barHeight, Theming.islandHeight) + root.pad + 48 * Theming.paddingMultiplier) : 0
    implicitHeight: root.isVertical ? 0 : Math.round(Math.max(Theming.barHeight, Theming.islandHeight) + root.pad + 48 * Theming.paddingMultiplier)

    // Purely visual: empty input region, everything passes through.
    mask: Region {
        item: null
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        opacity: (root.bar && MatusOverlays.shellReady && !root.fullscreenDisabled) ? root.bar.revealProgress : 0
        visible: opacity > 0.001

        transform: Translate {
            x: root.isVertical ? (root.bar ? root.bar.revealTranslateX : 0) : 0
            y: root.isVertical ? 0 : (root.bar ? root.bar.revealTranslateY : 0)
        }

        gradient: Gradient {
            orientation: root.isVertical ? Gradient.Horizontal : Gradient.Vertical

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

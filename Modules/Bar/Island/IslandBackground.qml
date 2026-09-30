pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Visual

// Dynamic Island background renderer (pill and notch modes):
// Directly hosted inside DynamicIsland at z: 0 to layer above bar content
// with full shell drop-shadow casting in both rest and expanded states.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property bool expanded: false
    // Largest island footprint — the shadow layer renders at this fixed size so
    // the width/height morph never re-allocates its FBO (perf.md §1: never put
    // layers on size-animating items).
    property real maxWidth: 0
    property real maxHeight: 0
    property var morphCurve: MatusMotion.curveStandard

    // --- Island Geometry Mappings ---
    readonly property bool isIsland: bar && bar.isIsland
    readonly property bool isPill: isIsland && bar.isIslandPill
    readonly property bool isNotch: isIsland && bar.isIslandNotch
    readonly property real roundedCornerRadius: Theming.bulgeSizeSm
    readonly property real islandRadius: Theming.radiusLg
    readonly property real compactRadius: root.height / 2
    readonly property real effectiveRadius: root.expanded ? islandRadius : compactRadius
    readonly property int shadowMargin: Theming.shellShadowBlurMax

    anchors.fill: parent

    // Shadow host container: fixed max-bounding-box (island max footprint plus
    // blur margin) allocated once, with the morphing shape centered inside it.
    Item {
        id: shadowHost

        width: Math.max(root.width, root.maxWidth) + 2 * root.shadowMargin
        height: Math.max(root.height, root.maxHeight) + 2 * root.shadowMargin
        anchors.centerIn: parent
        layer.enabled: MatusConfig.appearance.shadowsEnabled
        layer.smooth: true

        layer.effect: MultiEffect {
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }

        // Pill mode: floating capsule morphing corner radius and drop shadow
        Rectangle {
            id: pillShape

            visible: root.isPill
            anchors.centerIn: parent
            width: root.width
            height: root.height
            radius: root.effectiveRadius
            color: Theming.surface
            opacity: Theming.floatSurfaceOpacity

            Behavior on radius {
                NumberAnimation {
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.morphCurve
                }
            }
        }

        // Notch mode: concaved shape fused to top screen bezel
        MatusConcavedRect {
            id: notchShape

            visible: root.isNotch
            // Glued to the island's top edge (bezel seam), centered horizontally
            // with one fillet overhang per side.
            x: (parent.width - width) / 2
            y: (parent.height - root.height) / 2
            width: root.width + 2 * root.roundedCornerRadius
            height: root.height
            color: Theming.connectedSurface
            connectTop: true
            connectLeft: true
            connectRight: true
            bodyX: root.roundedCornerRadius
            bodyWidth: root.width
            bottomLeftRadius: root.effectiveRadius
            bottomRightRadius: root.effectiveRadius
            fillets: [
                {
                    "x": 0,
                    "y": -1,
                    "size": root.roundedCornerRadius,
                    "corner": MatusConcavedRect.CornerEnum.TopRight
                },
                {
                    "x": width - root.roundedCornerRadius,
                    "y": -1,
                    "size": root.roundedCornerRadius,
                    "corner": MatusConcavedRect.CornerEnum.TopLeft
                }
            ]

            Behavior on bottomLeftRadius {
                NumberAnimation {
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.morphCurve
                }
            }

            Behavior on bottomRightRadius {
                NumberAnimation {
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.morphCurve
                }
            }
        }
    }
}

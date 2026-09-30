pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Dynamic Island background renderer (pill and notch modes):
// Directly hosted inside DynamicIsland at z: 0 to layer above bar content
// with full shell drop-shadow casting in both rest and expanded states.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property bool expanded: false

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

    // Shadow host container: extended by shadowMargin to allow blur spread
    Item {
        id: shadowHost

        anchors.fill: parent
        anchors.margins: -root.shadowMargin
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
            anchors.fill: parent
            anchors.margins: root.shadowMargin
            radius: root.effectiveRadius
            color: Theming.surface
            opacity: Theming.floatSurfaceOpacity

            Behavior on radius {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }

        // Notch mode: concaved shape fused to top screen bezel
        MatusConcavedRect {
            id: notchShape

            visible: root.isNotch
            x: root.shadowMargin - root.roundedCornerRadius
            y: root.shadowMargin
            width: parent.width - 2 * root.shadowMargin + 2 * root.roundedCornerRadius
            height: parent.height - 2 * root.shadowMargin
            color: Theming.connectedSurface
            connectTop: true
            connectLeft: true
            connectRight: true
            bodyX: root.roundedCornerRadius
            bodyWidth: parent.width - 2 * root.shadowMargin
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
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on bottomRightRadius {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }
    }
}

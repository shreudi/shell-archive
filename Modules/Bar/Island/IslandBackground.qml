pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Dynamic Island background renderer (pill and notch modes):
// Morphs width, height, and corner radius in lockstep with DynamicIsland content,
// matching the DrawerBackground animation contract.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property real topThickness: 0

    // --- Island Geometry Mappings ---
    readonly property bool hasBar: bar !== null
    readonly property bool isIsland: bar && bar.isIsland
    readonly property bool isPill: isIsland && bar.isIslandPill
    readonly property bool isNotch: isIsland && bar.isIslandNotch
    readonly property int frameInset: isNotch ? 0 : (bar ? (bar.frameInset + bar.topPad + Math.floor(Theming.barPadding / 2)) : 0)
    readonly property real roundedCornerRadius: Theming.bulgeSizeSm
    readonly property real islandRadius: Theming.radiusLg
    readonly property real compactRadius: root.islandHeight / 2
    readonly property real effectiveRadius: (bar && bar.islandExpanded) ? islandRadius : compactRadius
    readonly property real islandShapeHeight: Math.max(islandRadius + roundedCornerRadius, islandHeight)

    property real islandWidth: (bar && bar.dynamicIsland) ? bar.dynamicIsland.targetWidth : (bar ? bar.islandWidth : 0)
    property real islandHeight: (bar && bar.dynamicIsland) ? bar.dynamicIsland.targetHeight : (bar ? bar.islandHeight : 0)
    property real islandRevealProgress: bar ? bar.revealProgress : 1

    anchors.fill: parent
    visible: root.hasBar && root.isIsland

    // --- Animations ---
    Behavior on islandWidth {
        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    Behavior on islandHeight {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    Behavior on islandRevealProgress {
        MatusAnim {
            type: MatusAnim.SlowEffects
        }
    }

    // Island visuals
    Item {
        id: islandVisuals

        readonly property real pillWidth: root.islandWidth + 2

        width: pillWidth + 2 * Theming.bulgeSizeSm
        // Float/Pill mode keeps full height and translates; Notch mode grows a clip curtain.
        height: root.isPill ? root.islandShapeHeight : (root.islandShapeHeight + Theming.bulgeSizeSm) * root.islandRevealProgress
        opacity: root.isPill ? Theming.floatSurfaceOpacity : 1
        anchors.top: parent.top
        anchors.topMargin: root.isPill ? root.frameInset : 0
        anchors.horizontalCenter: parent.horizontalCenter

        clip: !root.isPill

        transform: Translate {
            y: root.isPill ? (bar ? bar.revealTranslateY : 0) : 0
        }

        Item {
            id: islandShapes

            width: parent.width
            height: root.islandShapeHeight
            anchors.top: parent.top

            // Pill mode: floating capsule morphing width, height and corner radius
            Rectangle {
                visible: root.isPill
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.islandWidth
                height: root.islandHeight
                radius: root.effectiveRadius
                color: Theming.surface

                Behavior on radius {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }

            // Notch mode: single silhouette concaved rectangle fused to top edge
            MatusConcavedRect {
                visible: !root.isPill
                anchors.fill: parent
                color: Theming.connectedSurface
                connectTop: true
                connectLeft: true
                connectRight: true
                bodyX: root.roundedCornerRadius
                bodyWidth: parent.width - 2 * root.roundedCornerRadius
                bottomLeftRadius: root.effectiveRadius
                bottomRightRadius: root.effectiveRadius
                fillets: [
                    {
                        "x": 0,
                        "y": root.topThickness > 0 ? (root.topThickness - 1) : -1,
                        "size": root.roundedCornerRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": parent.width - root.roundedCornerRadius,
                        "y": root.topThickness > 0 ? (root.topThickness - 1) : -1,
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
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Visual
import qs.Modules.Bar

// Dynamic Island background renderer (pill and notch modes):
// Directly hosted inside DynamicIsland at z: 0 to layer above bar content
// with full shell drop-shadow casting in both rest and expanded states.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property bool expanded: false
    property real maxWidth: 0
    property real maxHeight: 0
    property var morphCurve: MatusMotion.curveStandard

    // --- Island Geometry Mappings ---
    readonly property bool isIsland: bar && bar.geometry.isDynamicIslandActive
    // Bar edge as geometry Orientation/Edge; MatusConfig fallback covers the null-bar startup edge.
    readonly property int barOrientation: bar && bar.geometry ? bar.geometry.orientation : ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal)
    readonly property int barEdge: bar && bar.geometry ? bar.geometry.edge : ((MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? BarGeometry.Edge.End : BarGeometry.Edge.Start)
    readonly property bool isPill: isIsland && bar.geometry.isDynamicIslandPill
    readonly property bool isNotch: isIsland && bar.geometry.isDynamicIslandNotch
    readonly property real roundedCornerRadius: MatusConfig.bar.island.roundCornerSize
    readonly property real islandRadius: roundedCornerRadius
    readonly property real compactRadius: root.height / 2
    readonly property real effectiveRadius: root.expanded ? islandRadius : compactRadius
    readonly property int shadowMargin: Theming.shellShadowBlurMax

    anchors.fill: parent

    // Shadow host container: fixed max-bounding-box (island max footprint plus
    // blur margin) allocated once, with the morphing shape centered inside it.
    Item {
        id: shadowHost

        width: Math.max(root.width, root.maxWidth) + 2 * (root.shadowMargin + root.roundedCornerRadius)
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
            width: root.width > 0 ? root.width : (root.bar && root.bar.dynamicIsland ? root.bar.dynamicIsland.currentWidth : 0)
            height: root.height > 0 ? root.height : (root.bar && root.bar.dynamicIsland ? root.bar.dynamicIsland.currentHeight : 0)
            radius: root.effectiveRadius
            color: Theming.surface
            opacity: MatusConfig.bar.island.transparent ? MatusConfig.appearance.baseTransparency : 1.0

            Behavior on radius {
                NumberAnimation {
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.morphCurve
                }
            }
        }

        // Notch mode: concaved shape fused to screen bezel
        MatusConcavedRect {
            id: notchShape

            visible: root.isNotch
            x: (parent.width - width) / 2
            y: (parent.height - root.height) / 2
            width: (root.width > 0 ? root.width : (root.bar && root.bar.dynamicIsland ? root.bar.dynamicIsland.currentWidth : 0)) + 2 * root.roundedCornerRadius
            height: root.height > 0 ? root.height : (root.bar && root.bar.dynamicIsland ? root.bar.dynamicIsland.currentHeight : 0)
            color: Theming.connectedSurface
            opacity: MatusConfig.bar.island.transparent ? Theming.connectedSurfaceOpacity : 1.0
            // needs own layer to avoid shadow bleed overlap
            layer.enabled: opacity < 1.0
            layer.smooth: true
            connectTop: !(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End)
            connectBottom: root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End
            connectLeft: true
            connectRight: true
            bodyX: root.roundedCornerRadius
            bodyWidth: root.width > 0 ? root.width : (root.bar && root.bar.dynamicIsland ? root.bar.dynamicIsland.currentWidth : 0)
            topLeftRadius: (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.effectiveRadius : 0
            topRightRadius: (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.effectiveRadius : 0
            bottomLeftRadius: !(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.effectiveRadius : 0
            bottomRightRadius: !(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? root.effectiveRadius : 0
            fillets: root.roundedCornerRadius <= 0 ? [] : (!(root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End) ? [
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
                ] : [
                    {
                        "x": 0,
                        "y": height - root.roundedCornerRadius + 1,
                        "size": root.roundedCornerRadius,
                        "corner": MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": width - root.roundedCornerRadius,
                        "y": height - root.roundedCornerRadius + 1,
                        "size": root.roundedCornerRadius,
                        "corner": MatusConcavedRect.CornerEnum.BottomLeft
                    }
                ])

            Behavior on topLeftRadius {
                NumberAnimation {
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.morphCurve
                }
            }

            Behavior on topRightRadius {
                NumberAnimation {
                    duration: MatusMotion.durationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.morphCurve
                }
            }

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

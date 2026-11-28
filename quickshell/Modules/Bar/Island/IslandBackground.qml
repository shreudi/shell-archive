pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Modules.Bar
import qs.Modules.UnifiedShell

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
    readonly property real effectiveRadius: root.expanded || root.isNotch ? islandRadius : compactRadius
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

        // Independent notches keep the SDF silhouette but bypass shell-wide opacity.
        BlobField {
            id: notchField

            anchors.fill: parent
            visible: root.isNotch && MatusConfig.bar.mode !== "connected"
            tint: Theming.connectedSurface
            floatTint: Theming.connectedSurface
            floatAlpha: MatusConfig.bar.island.transparent ? MatusConfig.appearance.baseTransparency : 1.0
            smoothing: 14
            shapes: {
                const islandWidth = root.width > 0 ? root.width : (root.bar && root.bar.dynamicIsland ? root.bar.dynamicIsland.currentWidth : 0)
                const islandHeight = root.height > 0 ? root.height : (root.bar && root.bar.dynamicIsland ? root.bar.dynamicIsland.currentHeight : 0)
                if (islandWidth <= 0 || islandHeight <= 0)
                    return []
                const radius = root.roundedCornerRadius
                const islandAtTop = root.barOrientation === BarGeometry.Orientation.Vertical || root.barEdge === BarGeometry.Edge.Start
                const x = (shadowHost.width - islandWidth) / 2
                const y = (shadowHost.height - islandHeight) / 2
                const corners = islandAtTop ? {
                    tl: 0,
                    tr: 0,
                    br: root.effectiveRadius,
                    bl: root.effectiveRadius
                } : {
                    tl: root.effectiveRadius,
                    tr: root.effectiveRadius,
                    br: 0,
                    bl: 0
                }
                const shapes = [
                    {
                        id: "island",
                        x: x,
                        y: y,
                        width: islandWidth,
                        height: islandHeight,
                        corners: corners,
                        joins: "islandEdge",
                        fuse: radius,
                        material: 1
                    }
                ]
                if (radius > 0)
                    shapes.push({
                        id: "islandEdge",
                        x: x - radius,
                        y: islandAtTop ? y - radius : y + islandHeight,
                        width: islandWidth + 2 * radius,
                        height: radius,
                        corners: {
                            tl: 0,
                            tr: 0,
                            br: 0,
                            bl: 0
                        },
                        material: 1
                    })
                return shapes
            }
        }
    }
}

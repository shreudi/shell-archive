pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Modules.Bar
import qs.Modules.Drawers
import qs.Modules.Bar.Background as BarBackgrounds
import qs.Modules.Bar.Island
import qs.Modules.Bar.Popout
import qs.Modules.Bar.Sidebar as BarSidebar
import qs.Modules.Drawers.Dock

// The whole unified shell backgrounds, renders the bar, drawers, popup and frame shape.
Item {
    id: root

    property var targetScreen: null
    property var bar: null
    property var drawers: null
    property real outerClipRadius: 0

    property HyprlandMonitor monitor: targetScreen ? Hyprland.monitorFor(targetScreen) : null
    readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)

    readonly property int baseThickness: MatusConfig.bar.connectedFrameThickness
    readonly property real _fullscreenRevealProgress: {
        const barP = root.bar ? root.bar.state.revealProgress : 0
        const islandP = (root.bar && root.bar.geometry && root.bar.geometry.isVertical && root.bar.geometry.isDynamicIslandActive) ? root.bar.state.dynamicIslandRevealProgress : 0
        const drawerP = root.panelRevealProgress
        const topPopoutP = popoutTopBg.revealProgress
        return Math.max(0, Math.min(1, Math.max(barP, islandP, drawerP, topPopoutP)))
    }
    readonly property bool frameRingVisible: MatusConfig.bar.mode === "connected" && (!fullscreen || (root.hasBar && MatusEditMode.presented) || root._fullscreenRevealProgress > 0)
    property real _editFrameProgress: (!(root.hasBar && MatusEditMode.active) || MatusEditMode.showBar || MatusEditMode.showDock) ? 1.0 : 0.0

    // In fullscreen: reveal only while a bar, drawer, island, or top popout is active; otherwise full opacity.
    readonly property real hoverProgress: {
        if (!frameRingVisible)
            return 0

        if (fullscreen && !(root.hasBar && MatusEditMode.presented))
            return root._fullscreenRevealProgress

        return 1
    }
    readonly property real _frameScale: root.hoverProgress * root._editFrameProgress

    // Top / Bottom: in hugging mode the bar IS the frame strip so blend from bar height to base frame.
    readonly property real topThickness: {
        if (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.Start && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root._frameScale * (1 - root.barRevealProgress)

        return root.baseThickness * root._frameScale
    }
    readonly property real leftThickness: {
        // Connected-hugging sidebar: the band on its edge swells with the reveal —
        // the sidebar IS the frame fill, same blend as the hugging bar edge.
        if (sidebarBg.frameFillActive && sidebarBg.frameFillLeft && root.frameRingVisible)
            return sidebarBg.frameFillWidth + root.baseThickness * root._frameScale * (1 - sidebarBg.frameFillProgress)

        if (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.Start && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root._frameScale * (1 - root.barRevealProgress)

        return root.baseThickness * root._frameScale
    }
    readonly property real rightThickness: {
        // Connected-hugging sidebar: the band on its edge swells with the reveal —
        // the sidebar IS the frame fill, same blend as the hugging bar edge.
        if (sidebarBg.frameFillActive && !sidebarBg.frameFillLeft && root.frameRingVisible)
            return sidebarBg.frameFillWidth + root.baseThickness * root._frameScale * (1 - sidebarBg.frameFillProgress)

        if (root.barOrientation === BarGeometry.Orientation.Vertical && root.barEdge === BarGeometry.Edge.End && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root._frameScale * (1 - root.barRevealProgress)

        return root.baseThickness * root._frameScale
    }
    readonly property real bottomThickness: {
        if (root.barOrientation === BarGeometry.Orientation.Horizontal && root.barEdge === BarGeometry.Edge.End && root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root._frameScale * (1 - root.barRevealProgress)

        return root.baseThickness * root._frameScale
    }
    readonly property real innerRadius: {
        if (fullscreen && !(root.hasBar && MatusEditMode.presented))
            return MatusConfig.appearance.screenCornerRadius * root._fullscreenRevealProgress

        return MatusConfig.appearance.screenCornerRadius * root._editFrameProgress
    }

    readonly property int barOrientation: bar && bar.geometry ? bar.geometry.orientation : ((MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right") ? BarGeometry.Orientation.Vertical : BarGeometry.Orientation.Horizontal)
    readonly property int barEdge: bar && bar.geometry ? bar.geometry.edge : ((MatusConfig.bar.position === "bottom" || MatusConfig.bar.position === "right") ? BarGeometry.Edge.End : BarGeometry.Edge.Start)
    readonly property real barRevealProgress: bar ? bar.state.revealProgress : 1
    readonly property bool hasBar: {
        if (!bar)
            return false

        if (!bar.screen)
            return true

        return bar.screen === targetScreen
    }
    readonly property real barContentHeight: bar ? bar.geometry.thickness : 0
    readonly property bool isHugging: bar && bar.geometry.isHugging
    readonly property real panelRevealProgress: drawerBg.panelRevealProgress

    // Each field feed groups its shapes, optional dent, and deformation map.
    readonly property var _feeders: [barBg.fieldFeed, popoutBg.fieldFeed, popoutTopBg.fieldFeed, drawerBg.fieldFeed, sidebarBg.fieldFeed, islandBg.fieldFeed]

    readonly property var deforms: {
        const merged = {}
        for (let i = 0; i < root._feeders.length; i++) {
            const d = root._feeders[i].deforms
            if (!d)
                continue
            for (const key in d)
                merged[key] = d[key]
        }
        return merged
    }

    function _insertStrongestDent(strongest: var, dent: var): void {
        if (!dent)
            return
        let insertAt = strongest.length
        for (let j = 0; j < strongest.length; j++) {
            if (Math.abs(dent.depth) > Math.abs(strongest[j].depth)) {
                insertAt = j
                break
            }
        }
        strongest.splice(insertAt, 0, dent)
        if (strongest.length > 3)
            strongest.pop()
    }

    function _strongestDents() {
        const strongest = []
        for (let i = 0; i < root._feeders.length; i++) {
            const feeder = root._feeders[i]
            if (!feeder)
                continue
            if (feeder.dent)
                root._insertStrongestDent(strongest, feeder.dent)
            if (feeder.dents) {
                for (let k = 0; k < feeder.dents.length; k++)
                    root._insertStrongestDent(strongest, feeder.dents[k])
            }
        }
        return strongest
    }

    Behavior on _editFrameProgress {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    Item {
        id: shellBackground

        // The ONE fade for the whole silhouette (opaque in OLED mode, baseTransparency
        // otherwise) — never per container, see bar-panels.md §1.4.
        // Group-opacity flattening is only needed when translucent; opaque 1.0 allocates 0 FBOs.
        opacity: Theming.shellSurfaceOpacity
        layer.enabled: Theming.shellSurfaceOpacity < 0.999
        anchors.fill: parent

        BarBackgrounds.BarBackground {
            id: barBg

            bar: root.bar
            targetScreen: root.targetScreen
            frameRingVisible: root.frameRingVisible
            popoutMotion: popoutBg.barMotion
        }

        DrawerBackground {
            id: drawerBg

            drawers: root.drawers
            frameActive: root.frameRingVisible
        }

        BarPopoutBackground {
            id: popoutBg

            hasBar: root.hasBar
        }

        BarPopoutTopBackground {
            id: popoutTopBg

            hasBar: root.hasBar
            frameActive: root.frameRingVisible
        }

        BarSidebar.SidebarBackground {
            id: sidebarBg

            bar: root.bar
            targetScreen: root.targetScreen
            frameActive: root.frameRingVisible
        }

        DockPreviewBackground {
            id: dockPreviewBg

            drawers: root.drawers
        }

        IslandConnectedBackground {
            id: islandBg

            bar: root.bar
            frameActive: root.frameRingVisible
        }

        // One SDF field draws the frame ring (thicknesses and inner radius from the
        // same single-source root bindings — hugging-bar blend and fullscreen hover
        // fade included) and every connected silhouette from the feeder descriptors:
        // bar waterdrop/section islands, drawers, connected popouts,
        // sidebar, dynamic-island notch. Cutouts and melts are unions.
        BlobField {
            id: shellField

            anchors.fill: parent
            tint: Theming.surface
            floatTint: Theming.surface
            smoothing: 14
            outerRadius: root.outerClipRadius
            framed: root.frameRingVisible
            frameLeft: root.leftThickness
            frameTop: root.topThickness
            frameRight: root.rightThickness
            frameBottom: root.bottomThickness
            frameRadius: root.innerRadius
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            shadowRadius: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
            // Strongest three wobbles win — the field exposes three dent slots.
            dents: root._strongestDents()
            shapeDent: popoutBg.fieldFeed.shapeDent
            shapes: {
                const out = []
                const feeders = root._feeders
                for (let i = 0; i < feeders.length; i++) {
                    const list = feeders[i].shapes
                    if (!list)
                        continue
                    for (let j = 0; j < list.length; j++)
                        out.push(list[j])
                }
                return out
            }
        }
    }
}

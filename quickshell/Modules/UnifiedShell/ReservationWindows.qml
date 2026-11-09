pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Modules.Bar

// Invisible PanelWindows that claim screen edge space so app windows don't
// slide under the frame ring, bar, or dock.
// Per-screen: the frame ring renders on every monitor (see ShellBackgrounds),
//   - Left/Right: frame ring thickness (connected mode only).
//   - Top:  max(frame thickness, bar zone) — bar adds its taller zone on primary.
//   - Bottom: max(frame thickness, dock zone) — dock adds its zone on primary.
// Reservations retract to -1 when the frame ring is hidden.
// If fullscreen doesn't apply reservation
Item {
    id: root

    readonly property var barScreen: Quickshell.screens[0]

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope

            required property var modelData
            readonly property var screen: modelData
            readonly property bool isPrimary: screen === root.barScreen
            readonly property var monitor: Hyprland.monitorFor(screen)
            readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)
            readonly property bool fullscreenDisabled: fullscreen && MatusState.disableShellOnFullscreen
            readonly property bool frameVisible: MatusConfig.bar.mode === "connected" && !fullscreen
            readonly property int frameZone: frameVisible ? MatusConfig.bar.connectedFrameThickness : -1

            // Top reservation — frame ring + bar/dock (primary only).
            PanelWindow {
                screen: screenScope.screen
                visible: MatusOverlays.shellReady && !screenScope.fullscreenDisabled && exclusiveZone > 0
                color: "transparent"
                WlrLayershell.namespace: "matushell:reservation"
                WlrLayershell.layer: WlrLayer.Top
                exclusionMode: ExclusionMode.Normal
                anchors.top: true
                anchors.left: true
                anchors.right: true
                exclusiveZone: {
                    var isBarTop = !MatusOverlays.barContent || (MatusOverlays.barContent.geometry.orientation === BarGeometry.Orientation.Horizontal && MatusOverlays.barContent.geometry.edge === BarGeometry.Edge.Start)
                    var isBarBottom = MatusOverlays.barContent && MatusOverlays.barContent.geometry.orientation === BarGeometry.Orientation.Horizontal && MatusOverlays.barContent.geometry.edge === BarGeometry.Edge.End
                    var bz = (screenScope.isPrimary && isBarTop && MatusOverlays.barContent) ? MatusOverlays.barContent.geometry.reservationZone : -1
                    var dz = (screenScope.isPrimary && isBarBottom && MatusOverlays.drawersContent) ? MatusOverlays.drawersContent.dockReservationZone : -1
                    var iz = (screenScope.isPrimary && MatusOverlays.barContent && MatusOverlays.barContent.geometry.isVertical && MatusOverlays.barContent.geometry.isDynamicIslandActive && !MatusOverlays.barContent.state.dynamicIslandEffectiveAutoHide) ? Math.round(MatusOverlays.barContent.geometry.dynamicIslandFarEdge) : -1
                    return Math.max(screenScope.frameZone, Math.max(bz, Math.max(dz, iz)))
                }

                mask: Region {
                    item: null
                }
            }

            // Bottom reservation — frame ring + dock/bar (primary only).
            PanelWindow {
                screen: screenScope.screen
                visible: MatusOverlays.shellReady && !screenScope.fullscreenDisabled && exclusiveZone > 0
                color: "transparent"
                WlrLayershell.namespace: "matushell:reservation"
                WlrLayershell.layer: WlrLayer.Top
                exclusionMode: ExclusionMode.Normal
                anchors.bottom: true
                anchors.left: true
                anchors.right: true
                exclusiveZone: {
                    var isBarBottom = MatusOverlays.barContent && MatusOverlays.barContent.geometry.orientation === BarGeometry.Orientation.Horizontal && MatusOverlays.barContent.geometry.edge === BarGeometry.Edge.End
                    var bz = (screenScope.isPrimary && isBarBottom && MatusOverlays.barContent) ? MatusOverlays.barContent.geometry.reservationZone : -1
                    var dz = (screenScope.isPrimary && !isBarBottom && MatusOverlays.drawersContent) ? MatusOverlays.drawersContent.dockReservationZone : -1
                    return Math.max(screenScope.frameZone, Math.max(bz, dz))
                }

                mask: Region {
                    item: null
                }
            }

            // Left reservation — frame ring + vertical bar (primary only).
            PanelWindow {
                screen: screenScope.screen
                visible: MatusOverlays.shellReady && !screenScope.fullscreenDisabled && exclusiveZone > 0
                color: "transparent"
                WlrLayershell.namespace: "matushell:reservation"
                WlrLayershell.layer: WlrLayer.Top
                exclusionMode: ExclusionMode.Normal
                anchors.left: true
                anchors.top: true
                anchors.bottom: true
                exclusiveZone: {
                    var bz = (screenScope.isPrimary && MatusOverlays.barContent && MatusOverlays.barContent.geometry.isVertical && MatusOverlays.barContent.geometry.edge === BarGeometry.Edge.Start) ? MatusOverlays.barContent.geometry.reservationZone : -1
                    return Math.max(screenScope.frameZone, bz)
                }

                mask: Region {
                    item: null
                }
            }

            // Right reservation — frame ring + vertical bar (primary only).
            PanelWindow {
                screen: screenScope.screen
                visible: MatusOverlays.shellReady && !screenScope.fullscreenDisabled && exclusiveZone > 0
                color: "transparent"
                WlrLayershell.namespace: "matushell:reservation"
                WlrLayershell.layer: WlrLayer.Top
                exclusionMode: ExclusionMode.Normal
                anchors.right: true
                anchors.top: true
                anchors.bottom: true
                exclusiveZone: {
                    var bz = (screenScope.isPrimary && MatusOverlays.barContent && MatusOverlays.barContent.geometry.isVertical && MatusOverlays.barContent.geometry.edge === BarGeometry.Edge.End) ? MatusOverlays.barContent.geometry.reservationZone : -1
                    return Math.max(screenScope.frameZone, bz)
                }

                mask: Region {
                    item: null
                }
            }
        }
    }
}

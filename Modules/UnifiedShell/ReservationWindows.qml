pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core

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
            readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitor ? monitor.name : "")
            readonly property bool fullscreenDisabled: fullscreen && MatusState.disableShellOnFullscreen
            readonly property bool frameVisible: MatusConfig.bar.mode === "connected" && !fullscreen
            readonly property int frameZone: frameVisible ? MatusConfig.bar.connectedFrameThickness : -1

            // Top reservation — frame ring + bar (primary only).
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
                    var bz = screenScope.isPrimary && MatusOverlays.barContent ? MatusOverlays.barContent.barReservationZone : -1;
                    return Math.max(screenScope.frameZone, bz);
                }

                mask: Region {
                    item: null
                }
            }

            // Bottom reservation — frame ring + dock (primary only).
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
                    var dz = screenScope.isPrimary && MatusOverlays.drawersContent ? MatusOverlays.drawersContent.dockReservationZone : -1;
                    return Math.max(screenScope.frameZone, dz);
                }

                mask: Region {
                    item: null
                }
            }

            // Left reservation — frame ring only.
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
                exclusiveZone: screenScope.frameZone

                mask: Region {
                    item: null
                }
            }

            // Right reservation — frame ring only.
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
                exclusiveZone: screenScope.frameZone

                mask: Region {
                    item: null
                }
            }
        }
    }
}

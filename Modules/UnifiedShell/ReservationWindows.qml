pragma ComponentBehavior: Bound

// Invisible PanelWindows that claim screen edge space so app windows don't
// slide under the frame ring, bar, or dock. The unified shell panel uses
// ExclusionMode.Ignore (needed to cover the full screen for the frame ring),
// so it cannot reserve space itself — that job is delegated here.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core

// Per-screen: the frame ring renders on every monitor (see ScreenFrameContent),
// so reservations follow. Four edge-anchored PanelWindows per screen reserve:
//   - Left/Right: frame ring thickness (connected mode only).
//   - Top:  max(frame thickness, bar zone) — bar adds its taller zone on primary.
//   - Bottom: max(frame thickness, dock zone) — dock adds its zone on primary.
// Reservations retract to -1 when the frame ring is hidden (fullscreen auto
// mode), matching ScreenFrameContent.frameRingVisible exactly.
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
            // Mirrors ScreenFrameContent.frameRingVisible — frame ring reserves
            // space only while it's actually drawing on this screen.
            readonly property bool frameVisible: MatusConfig.barMode === "connected" && !fullscreen
            readonly property int frameZone: frameVisible ? MatusConfig.screenFrameThickness : -1

            // Top reservation — frame ring + bar (primary only).
            PanelWindow {
                screen: screenScope.screen
                visible: MatusOverlays.shellReady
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
                visible: MatusOverlays.shellReady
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
                visible: MatusOverlays.shellReady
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
                visible: MatusOverlays.shellReady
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

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

// Invisible PanelWindows that claim screen edge space so app windows don't
// slide under the bar or dock. The unified panel uses ExclusionMode.Ignore
// (needed to cover the full screen for the frame ring), so it cannot reserve
// space itself — that job is delegated here.
//
// Single-screen: bar and dock are primary-screen-only, matching old behavior.
Item {
    id: root

    readonly property var barScreen: Quickshell.screens[0]

    // Top reservation — prevents windows from tiling under the bar.
    // exclusiveZone driven by BarContent.barReservationZone (barAutoHide → -1).
    PanelWindow {
        screen: root.barScreen
        visible: true
        color: "transparent"
        WlrLayershell.namespace: "matushell:reservation"
        WlrLayershell.layer: WlrLayer.Top
        exclusionMode: ExclusionMode.Normal
        anchors.top: true
        anchors.left: true
        anchors.right: true
        exclusiveZone: MatusOverlays.barContent ? MatusOverlays.barContent.barReservationZone : -1

        mask: Region {
            item: null
        }
    }

    // Bottom reservation — prevents windows from tiling under the dock.
    // exclusiveZone driven by DrawersContent.dockReservationZone (no dock → -1).
    PanelWindow {
        screen: root.barScreen
        visible: true
        color: "transparent"
        WlrLayershell.namespace: "matushell:reservation"
        WlrLayershell.layer: WlrLayer.Top
        exclusionMode: ExclusionMode.Normal
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        exclusiveZone: MatusOverlays.drawersContent ? MatusOverlays.drawersContent.dockReservationZone : -1

        mask: Region {
            item: null
        }
    }
}

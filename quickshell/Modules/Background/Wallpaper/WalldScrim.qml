pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components.Animations

// Compositor-blur scrim for delegated (skwd-walld) wallpapers. The delegated
// renderer's surface cannot be captured from QML, so blur comes from Hyprland's
// layerrule instead: the translucent scrim sits above it and everything beneath
// (walld wallpaper + desktop widgets) is frosted behind its pixels.
Variants {
    id: root

    model: Quickshell.screens

    PanelWindow {
        id: scrimWindow

        required property var modelData

        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        readonly property bool fullscreenMonitor: MatusHyprlandState.isMonitorFullscreen(monitor)
        readonly property bool monitorHasWindows: MatusHyprlandState.monitorHasWindows(monitor)
        readonly property bool scrimActive: MatusConfig.configLoaded && MatusConfig.wallpaper.windowBlur.enabled && MatusWallpaperService.walldRendering && monitorHasWindows && !fullscreenMonitor && !MatusLockService.locked

        visible: scrimActive

        // Hide is instant by design — matches WindowBlur's policy
        onScrimActiveChanged: {
            if (scrimActive)
                scrimFade.restart()
            else
                scrimDim.opacity = 0
        }

        screen: modelData
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "matushell:frost"
        mask: Region {}
        color: "transparent"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // Dim tint; blur behind it comes from the matushell-blur layer rule.
        // Dim off keeps a 2% carrier — a fully transparent surface gives the
        // compositor no pixels to blur behind and the frost silently dies.
        Rectangle {
            id: scrimDim

            anchors.fill: parent
            color: Theming.withAlpha(Theming.surface, MatusConfig.wallpaper.windowBlur.dim ? 0.6 : 0.02)
            opacity: 0

            MatusAnim {
                id: scrimFade

                target: scrimDim
                property: "opacity"
                to: 1
                type: MatusAnim.SlowEffects
            }
        }
    }
}

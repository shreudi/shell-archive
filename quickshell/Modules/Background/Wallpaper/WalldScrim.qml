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
        // Vertical alpha ramp: the top crosses the frost ignore_alpha threshold
        // before the bottom, so the frost sweeps down over the fade instead of
        // popping. Values are coupled to the ignore formula in
        // updateHyprlandLayerRules (ignore = 0.95 × bottom alpha); the carrier
        // floor keeps real pixels when dim is 0% — a fully transparent surface
        // gives the compositor no pixels to blur behind and the frost dies.
        Rectangle {
            id: scrimDim

            readonly property real _topAlpha: 0.02 + 0.58 * MatusConfig.wallpaper.windowBlur.dimStrength / 100.0
            readonly property real _bottomAlpha: 0.016 + 0.464 * MatusConfig.wallpaper.windowBlur.dimStrength / 100.0

            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Theming.withAlpha(Theming.surface, scrimDim._topAlpha)
                }

                GradientStop {
                    position: 1
                    color: Theming.withAlpha(Theming.surface, scrimDim._bottomAlpha)
                }
            }
            opacity: 0

            NumberAnimation {
                id: scrimFade

                target: scrimDim
                property: "opacity"
                to: 1
                duration: MatusMotion.scaledMs(MatusConfig.wallpaper.windowBlur.fadeMs)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveSlowEffects
            }
        }
    }
}

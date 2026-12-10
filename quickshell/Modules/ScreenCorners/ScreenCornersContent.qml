pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Components.Visual

Item {
    id: screenCorners

    // One corner-window set per monitor, fullscreen-aware
    Variants {
        model: Quickshell.screens

        Item {
            id: monitorScope

            required property ShellScreen modelData
            readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
            readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)

            CornerPanelWindow {
                screen: monitorScope.modelData
                corner: RoundCorner.CornerEnum.TopLeft
                fullscreen: monitorScope.fullscreen
            }

            CornerPanelWindow {
                screen: monitorScope.modelData
                corner: RoundCorner.CornerEnum.TopRight
                fullscreen: monitorScope.fullscreen
            }

            CornerPanelWindow {
                screen: monitorScope.modelData
                corner: RoundCorner.CornerEnum.BottomLeft
                fullscreen: monitorScope.fullscreen
            }

            CornerPanelWindow {
                screen: monitorScope.modelData
                corner: RoundCorner.CornerEnum.BottomRight
                fullscreen: monitorScope.fullscreen
            }
        }
    }

    // Overlay window anchored to the screen edge matching the corner
    component CornerPanelWindow: PanelWindow {
        id: cornerPanelWindow

        required property int corner
        required property bool fullscreen
        readonly property bool fullscreenDisabled: fullscreen && MatusState.disableShellOnFullscreen

        visible: !fullscreenDisabled && !MatusEditMode.presented && (MatusConfig.appearance.screenCornerMode === 1 || (MatusConfig.appearance.screenCornerMode === 2 && !fullscreen))
        WlrLayershell.namespace: "matushell:screencorners"
        WlrLayershell.layer: fullscreenDisabled ? WlrLayer.Top : WlrLayer.Overlay
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: cornerWidget.implicitWidth
        implicitHeight: cornerWidget.implicitHeight

        mask: Region {
            item: null
        }

        anchors {
            top: cornerWidget._isTop
            bottom: cornerWidget._isBottom
            left: cornerWidget._isLeft
            right: cornerWidget._isRight
        }

        // Opaque black simulates the laptop bezel the corner sits on
        RoundCorner {
            id: cornerWidget

            anchors.fill: parent
            corner: cornerPanelWindow.corner
            implicitSize: MatusConfig.appearance.screenCornerRadius
            color: "#000000"
        }
    }
}

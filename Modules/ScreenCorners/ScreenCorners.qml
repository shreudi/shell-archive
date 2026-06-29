import qs.Components.Visual
import qs.Core
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

Item {
    id: screenCorners

    Variants {
        model: Quickshell.screens

        Item {
            id: monitorScope

            required property var modelData
            property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
            readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitorScope.monitor.name)

            CornerPanelWindow {
                screen: modelData
                corner: RoundCorner.CornerEnum.TopLeft
                fullscreen: monitorScope.fullscreen
            }

            CornerPanelWindow {
                screen: modelData
                corner: RoundCorner.CornerEnum.TopRight
                fullscreen: monitorScope.fullscreen
            }

            CornerPanelWindow {
                screen: modelData
                corner: RoundCorner.CornerEnum.BottomLeft
                fullscreen: monitorScope.fullscreen
            }

            CornerPanelWindow {
                screen: modelData
                corner: RoundCorner.CornerEnum.BottomRight
                fullscreen: monitorScope.fullscreen
            }
        }
    }

    component CornerPanelWindow: PanelWindow {
        id: cornerPanelWindow

        property bool fullscreen
        property var corner

        visible: MatusConfig.configLoaded && (MatusConfig.screenCornerMode === 1 || (MatusConfig.screenCornerMode === 2 && !fullscreen))
        WlrLayershell.namespace: "matushell:screencorners"
        WlrLayershell.layer: WlrLayer.Overlay
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: cornerWidget.implicitWidth
        implicitHeight: cornerWidget.implicitHeight

        anchors {
            top: cornerWidget._isTop
            bottom: cornerWidget._isBottom
            left: cornerWidget._isLeft
            right: cornerWidget._isRight
        }

        RoundCorner {
            id: cornerWidget

            anchors.fill: parent
            corner: cornerPanelWindow.corner
            implicitSize: MatusConfig.screenCornerRadius
            color: "#000000"
        }
    }
}

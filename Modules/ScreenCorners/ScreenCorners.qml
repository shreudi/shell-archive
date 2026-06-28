import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Components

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
        readonly property bool _frameVisible: MatusConfig.barMode === "connected" && (MatusConfig.screenFrameMode !== 2 || !fullscreen)

        visible: MatusConfig.screenCornerMode === 1 || (MatusConfig.screenCornerMode === 2 && !fullscreen)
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
            implicitSize: MatusConfig.screenCornerRadius + (cornerPanelWindow._frameVisible ? MatusConfig.screenFrameThickness : 0)
            color: "#000000"
        }
    }
}

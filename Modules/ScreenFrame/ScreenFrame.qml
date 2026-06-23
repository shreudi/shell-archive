import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core

Item {
    id: screenFrame

    Variants {
        model: Quickshell.screens

        Item {
            id: monitorScope

            required property var modelData
            property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
            readonly property var workspacesForMonitor: Hyprland.workspaces.values.filter(function(workspace) {
                return workspace.monitor && workspace.monitor.name === monitorScope.monitor.name;
            })
            readonly property bool fullscreen: workspacesForMonitor.some(function(workspace) {
                if (!workspace.active)
                    return false;

                return workspace.toplevels.values.some(function(toplevel) {
                    return toplevel.wayland && toplevel.wayland.fullscreen;
                });
            })

            PanelWindow {
                id: frameWindow

                screen: monitorScope.modelData
                visible: MatusConfig.screenFrameMode === 1 || (MatusConfig.screenFrameMode === 2 && !monitorScope.fullscreen)
                WlrLayershell.namespace: "matushell:screenframe"
                WlrLayershell.layer: WlrLayer.Overlay
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                mask: Region {
                    item: null
                }

                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }

                Item {
                    opacity: MatusConfig.baseTransparency
                    anchors.fill: parent

                    Rectangle {
                        id: frameFill

                        anchors.fill: parent
                        color: Theming.surfaceContainer
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: frameMask
                            maskInverted: true
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                        }
                    }
                }

                Item {
                    id: frameMask

                    anchors.fill: parent
                    visible: false
                    layer.enabled: true

                    Rectangle {
                        x: MatusConfig.screenFrameThickness
                        y: MatusConfig.screenFrameThickness
                        width: parent.width - MatusConfig.screenFrameThickness * 2
                        height: parent.height - MatusConfig.screenFrameThickness * 2
                        radius: MatusConfig.screenCornerRadius
                        color: "white"
                        visible: width > 0 && height > 0
                    }
                }
            }
        }
    }
}

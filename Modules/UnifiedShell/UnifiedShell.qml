import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: unifiedShell

    property var barWindow: null
    property var drawersWindow: null

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: shellPanel

            required property var modelData

            screen: modelData
            visible: true
            WlrLayershell.namespace: "matushell:shell"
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

            Component.onCompleted: {
                MatusOverlays.registerShellPanel(modelData.name, shellPanel)
            }

            ScreenFrameContent {
                anchors.fill: parent
                z: 1
                targetScreen: shellPanel.modelData
                barWindow: unifiedShell.barWindow
                drawersWindow: unifiedShell.drawersWindow
            }
        }
    }
}

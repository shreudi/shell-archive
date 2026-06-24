import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: unifiedShell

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
        }
    }
}

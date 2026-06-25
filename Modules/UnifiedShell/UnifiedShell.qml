import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: unifiedShell

    property var drawersWindow: null
    property var osd: null

    // The bar is a single instance (mirrors the old standalone Bar PanelWindow which
    // defaulted to the primary screen). Lockscreen.qml also relies on screens[0].
    property var barScreen: Quickshell.screens[0]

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
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Input mask: capture only the bar's interactive hitboxes; everything else
            // passes through to windows below. Dock/launcher regions are added in Phase 4.
            mask: Region {
                Region {
                    item: barContentLoader.item ? barContentLoader.item.hoverHitbox : null
                }

                Region {
                    item: barContentLoader.item ? barContentLoader.item.contentHitbox : null
                }
            }

            Component.onCompleted: {
                MatusOverlays.registerShellPanel(modelData.name, shellPanel)
            }

            // Frame ring + bar/dock backgrounds
            ScreenFrameContent {
                anchors.fill: parent
                z: 1
                targetScreen: shellPanel.modelData
                barWindow: MatusOverlays.barContent
                drawersWindow: unifiedShell.drawersWindow
            }

            // Bar content (widgets, sub-panels, shortcuts) — single instance on the
            // primary screen. Gating avoids duplicating sub-panels per monitor.
            Loader {
                id: barContentLoader

                active: shellPanel.modelData === unifiedShell.barScreen
                anchors.fill: parent
                z: 2
                sourceComponent: BarContent {
                    anchors.fill: parent
                    shellPanel: shellPanel
                    screen: shellPanel.modelData
                    osd: unifiedShell.osd
                }
            }
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: unifiedShell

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
            // Keyboard focus goes Exclusive when the launcher needs text input,
            // driven by DrawersContent.needsKeyboardFocus.
            WlrLayershell.keyboardFocus: (drawersContentLoader.item && drawersContentLoader.item.needsKeyboardFocus) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Input mask: capture only the interactive hitboxes from bar + drawers;
            // everything else passes through to windows below.
            mask: Region {
                Region {
                    item: barContentLoader.item ? barContentLoader.item.hoverHitbox : null
                }

                Region {
                    item: barContentLoader.item ? barContentLoader.item.contentHitbox : null
                }

                Region {
                    item: drawersContentLoader.item ? drawersContentLoader.item.launcherHitbox : null
                }

                Region {
                    item: drawersContentLoader.item ? drawersContentLoader.item.dockHitbox : null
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
                drawersWindow: drawersContentLoader.item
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

            // Drawers content (dock + launcher + shortcuts) — single instance on
            // the primary screen, stacked above the bar for click-priority.
            Loader {
                id: drawersContentLoader

                active: shellPanel.modelData === unifiedShell.barScreen
                anchors.fill: parent
                z: 3
                sourceComponent: DrawersContent {
                    anchors.fill: parent
                    shellPanel: shellPanel
                    screen: shellPanel.modelData
                }
            }
        }
    }
}

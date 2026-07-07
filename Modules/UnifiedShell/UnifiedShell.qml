pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: unifiedShell

    // The bar is a single instance (mirrors the old standalone Bar PanelWindow which
    // defaulted to the primary screen). Lockscreen.qml also relies on screens[0].
    property var barScreen: Quickshell.screens[0]

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: shellPanel

            required property var modelData
            // ponytail: gate content reveal on shellReady. Window stays mapped
            // (no first-toggle lag) but content is opacity-0 until config and
            // both content modules are ready, then fades in once. Eliminates the
            // default-config -> saved-config geometry snap at boot.
            property real revealOpacity: MatusOverlays.shellReady ? 1.0 : 0.0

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
            mask: UnifiedShellMask {
                barContent: barContentLoader.item
                drawersContent: drawersContentLoader.item
            }

            Behavior on revealOpacity {
                NumberAnimation {
                    duration: Theming.plainDurationMedium1
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.plainEasingEmphasizedDecel
                }
            }

            // Frame ring + bar/dock backgrounds
            ScreenFrameContent {
                anchors.fill: parent
                z: 1
                opacity: shellPanel.revealOpacity
                targetScreen: shellPanel.modelData
                barWindow: barContentLoader.item
                drawersWindow: drawersContentLoader.item
            }

            // Bar content (widgets, sub-panels, shortcuts) — single instance on the
            // primary screen. Gating avoids duplicating sub-panels per monitor.
            Loader {
                id: barContentLoader

                active: shellPanel.modelData === unifiedShell.barScreen
                anchors.fill: parent
                z: 2
                opacity: shellPanel.revealOpacity
                // unifiedShell) don't resolve — only the injected modelData does.
                onLoaded: item.shellPanel = shellPanel

                sourceComponent: BarContent {
                    anchors.fill: parent
                    screen: shellPanel.modelData
                }
                // sourceComponent is an isolated context where outer ids (shellPanel,
            }

            // Drawers content (dock + launcher + shortcuts) — single instance on
            // the primary screen, stacked above the bar for click-priority.
            Loader {
                id: drawersContentLoader

                active: shellPanel.modelData === unifiedShell.barScreen
                anchors.fill: parent
                z: 3
                opacity: shellPanel.revealOpacity
                onLoaded: {
                    item.shellPanel = shellPanel;
                }

                sourceComponent: DrawersContent {
                    anchors.fill: parent
                    screen: shellPanel.modelData
                }
            }

            // Centralized overlays (CC, notifications, settings, etc.)
            Loader {
                id: overlaysLoader

                active: shellPanel.modelData === unifiedShell.barScreen
                anchors.fill: parent
                z: 4
                opacity: shellPanel.revealOpacity

                sourceComponent: UnifiedShellOverlays {
                    shellPanel: shellPanel
                    barWindow: barContentLoader.item
                }
            }

            // Centralized global shortcuts
            Loader {
                id: shortcutsLoader

                active: shellPanel.modelData === unifiedShell.barScreen

                sourceComponent: UnifiedShellShortcuts {}
            }
        }
    }
}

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
            id: shellWindow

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
            // OnDemand (never Exclusive) so the grab stays alive — the grab itself
            // delivers wl_keyboard::enter and retains focus even with the pointer
            // off-surface. Committing Exclusive at runtime makes Hyprland tear down
            // the grab via LayerSurface::onCommit → setGrab(nullptr) → cleared.
            // Driven by DrawersContent.needsKeyboardFocus.
            WlrLayershell.keyboardFocus: {
                if (drawersContentLoader.item && drawersContentLoader.item.needsKeyboardFocus)
                    return WlrKeyboardFocus.OnDemand;

                // Overlays (CC, Media Player, etc.) need OnDemand even on an empty
                // workspace, otherwise Esc-to-close and key handling break — same
                // rationale as the drawer branch above. No empty-workspace penalty.
                if (MatusOverlays.activePopups > 0)
                    return WlrKeyboardFocus.OnDemand;

                return WlrKeyboardFocus.None;
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Input mask: capture only the interactive hitboxes from bar + drawers;
            // everything else passes through to windows below.
            mask: MatusOverlays.activePopups > 0 ? null : unifiedShellMask

            UnifiedShellMask {
                id: unifiedShellMask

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
                opacity: shellWindow.revealOpacity
                targetScreen: shellWindow.modelData
                barWindow: barContentLoader.item
                drawersWindow: drawersContentLoader.item
            }

            // Bar content (widgets, sub-panels, shortcuts) — single instance on the
            // primary screen. Gating avoids duplicating sub-panels per monitor.
            Loader {
                id: barContentLoader

                active: shellWindow.modelData === unifiedShell.barScreen
                anchors.fill: parent
                z: 2
                opacity: shellWindow.revealOpacity
                onLoaded: item.shellPanel = shellWindow

                // sourceComponent is an isolated context where outer ids (shellWindow,
                // unifiedShell) don't resolve — only the injected modelData does.
                sourceComponent: BarContent {
                    anchors.fill: parent
                    screen: shellWindow.modelData
                }
            }

            // Drawers content (dock + launcher + shortcuts) — single instance on
            // the primary screen, stacked above the bar for click-priority.
            Loader {
                id: drawersContentLoader

                active: shellWindow.modelData === unifiedShell.barScreen
                anchors.fill: parent
                z: 3
                opacity: shellWindow.revealOpacity
                onLoaded: {
                    item.shellPanel = shellWindow;
                }

                sourceComponent: DrawersContent {
                    anchors.fill: parent
                    screen: shellWindow.modelData
                }
            }

            // Centralized overlays (CC, notifications, settings, etc.)
            Loader {
                id: overlaysLoader

                active: shellWindow.modelData === unifiedShell.barScreen
                anchors.fill: parent
                z: 4
                opacity: shellWindow.revealOpacity

                sourceComponent: UnifiedShellOverlays {
                    shellPanel: shellWindow
                    barWindow: barContentLoader.item
                }
            }

            // Centralized global shortcuts
            Loader {
                id: shortcutsLoader

                active: shellWindow.modelData === unifiedShell.barScreen

                sourceComponent: UnifiedShellShortcuts {}
            }
        }
    }
}

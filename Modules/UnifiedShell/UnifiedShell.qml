pragma ComponentBehavior: Bound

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
            // everything else passes through to windows below. Region uses item
            // geometry regardless of visibility, so each zone is gated on its
            // active state to avoid a full-screen catcher eating all clicks.
            mask: Region {
                Region {
                    item: (barContentLoader.item && barContentLoader.item.hoverZoneActive && MatusOverlays.activePopups === 0) ? barContentLoader.item.hoverHitbox : null
                }

                Region {
                    item: (barContentLoader.item && (!barContentLoader.item.effectiveAutoHide || barContentLoader.item.reveal)) ? barContentLoader.item.contentHitbox : null
                }

                Region {
                    item: (barContentLoader.item && barContentLoader.item.hoverZoneActive && barContentLoader.item.reveal && MatusOverlays.activePopups === 0) ? barContentLoader.item.bottomHoverHitbox : null
                }

                Region {
                    item: (drawersContentLoader.item && drawersContentLoader.item.launcherActive) ? drawersContentLoader.item.launcherHitbox : null
                }

                // Dock edge strip — always active when hover-revealable; shrinks to _frameInset
                // height when revealed (covers frame ring zone below islandContainer only).
                Region {
                    item: (drawersContentLoader.item && drawersContentLoader.item.dockHoverZoneActive) ? drawersContentLoader.item.dockEdgeHitbox : null
                }

                // Dock content — active when the dock or launcher is revealed.
                Region {
                    item: (drawersContentLoader.item && drawersContentLoader.item.reveal) ? drawersContentLoader.item.dockContentHitbox : null
                }

                // Dock top buffer — anti-close zone above content; only when hover-revealable and revealed.
                Region {
                    item: (drawersContentLoader.item && drawersContentLoader.item.dockHoverZoneActive && drawersContentLoader.item.reveal) ? drawersContentLoader.item.dockBufferHitbox : null
                }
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
                opacity: shellPanel.revealOpacity
                // unifiedShell) don't resolve — only the injected modelData does.
                onLoaded: {
                    item.shellPanel = shellPanel;
                    item.osd = unifiedShell.osd;
                }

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
        }
    }
}

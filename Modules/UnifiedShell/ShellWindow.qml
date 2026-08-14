pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Modules.Bar
import qs.Modules.Drawers

// The ONE unified surface (matushell:shell): full-screen PanelWindow hosting
// bar content, drawers content, overlays, and all shell backgrounds as plain
// Items in a fixed z-stack. Input passes through everything except the mask's
// interactive hitboxes. Caelestia-equivalent: ContentWindow.qml.
PanelWindow {
    id: shellWindow

    // --- Public API ---
    // Screen this surface covers; injected by UnifiedShell's Variants delegate.
    required property var shellScreen
    // Primary screen (hosts the single bar/drawers/overlays instances).
    required property var barScreen

    // ponytail: gate content reveal on shellReady. Window stays mapped
    // (no first-toggle lag) but content is opacity-0 until config and
    // both content modules are ready, then fades in once. Eliminates the
    // default-config -> saved-config geometry snap at boot.
    property real revealOpacity: MatusOverlays.shellReady ? 1.0 : 0.0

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

        // Popouts (CC, Media Player, etc.) need OnDemand even on an empty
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
    mask: MatusOverlays.activePopups > 0 ? null : shellMask

    Behavior on revealOpacity {
        NumberAnimation {
            duration: Theming.plainDurationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.plainEasingEmphasizedDecel
        }
    }

    ShellMask {
        id: shellMask

        barContent: barContentLoader.item
        drawersContent: drawersContentLoader.item
    }

    // --- Z-Stack ---
    // z1: shell backgrounds (frame ring + bar/dock/popout surfaces)
    ShellBackgrounds {
        anchors.fill: parent
        z: 1
        opacity: shellWindow.revealOpacity
        targetScreen: shellWindow.shellScreen
        bar: barContentLoader.item
        drawers: drawersContentLoader.item
    }

    // z2: bar content (widgets, sub-panels, shortcuts) — single instance on
    // the primary screen. Gating avoids duplicating sub-panels per monitor.
    Loader {
        id: barContentLoader

        active: shellWindow.shellScreen === shellWindow.barScreen
        anchors.fill: parent
        z: 2
        opacity: shellWindow.revealOpacity
        onLoaded: item.shellPanel = shellWindow

        // sourceComponent is an isolated context where outer ids (shellWindow)
        // don't resolve — only the injected modelData does.
        sourceComponent: BarContent {
            anchors.fill: parent
            screen: shellWindow.shellScreen
        }
    }

    // z3: drawers content (dock + launcher + shortcuts) — single instance on
    // the primary screen, stacked above the bar for click-priority.
    Loader {
        id: drawersContentLoader

        active: shellWindow.shellScreen === shellWindow.barScreen
        anchors.fill: parent
        z: 3
        opacity: shellWindow.revealOpacity
        onLoaded: item.shellPanel = shellWindow

        sourceComponent: DrawersContent {
            anchors.fill: parent
            screen: shellWindow.shellScreen
        }
    }

    // z4: hosted overlay panels (CC, notifications, settings, etc.)
    Loader {
        id: overlaysLoader

        active: shellWindow.shellScreen === shellWindow.barScreen
        anchors.fill: parent
        z: 4
        opacity: shellWindow.revealOpacity

        sourceComponent: ShellOverlays {
            shellPanel: shellWindow
            bar: barContentLoader.item
        }
    }

    // z5: centralized global shortcuts (no visuals)
    Loader {
        id: shortcutsLoader

        active: shellWindow.shellScreen === shellWindow.barScreen

        sourceComponent: ShellShortcuts {}
    }
}

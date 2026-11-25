pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Modules.Bar
import qs.Modules.Drawers

// The ONE unified shell surface (matushell:shell): full-screen PanelWindow hosting
PanelWindow {
    id: shellWindow

    // --- Public API ---
    required property var shellScreen
    required property var barScreen

    // --- Local State ---
    // Content beyond backgrounds exists only on the primary screen.
    readonly property bool isPrimary: shellScreen === barScreen

    // Direct scanout handling: when disableShellOnFullscreen is enabled and this monitor has a fullscreen window,
    // switch layer to Top and hide the surface so Hyprland's solitary direct scanout can engage.
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(shellScreen)
    readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)
    readonly property bool fullscreenDisabled: MatusState.disableShellOnFullscreen && fullscreen

    // gate content reveal on shellReady, content is opacity-0 until config and
    // both content modules are ready, then fades in once, so clean startup without flicker.
    property real revealOpacity: (MatusOverlays.shellReady && !fullscreenDisabled) ? 1.0 : 0.0

    visible: true
    WlrLayershell.namespace: "matushell:shell"
    WlrLayershell.layer: fullscreenDisabled ? WlrLayer.Top : WlrLayer.Overlay
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // Keyboard focus escalation. Hyprland only grants layer-surface keyboard on
    // map, on a None→Exclusive runtime commit, or via pointer hover — a
    // None→OnDemand runtime commit delivers nothing (LayerSurface.cpp onCommit),
    // so an OnDemand-only escalation leaves the launcher unfocused until the
    // cursor happens to move over it. The launcher therefore commits Exclusive
    // (guarded against session lock so the lock grab is never cleared);
    // closing flips back to None and Hyprland refocuses the last window.
    // Everything else stays OnDemand (never Exclusive) so an existing seat grab
    // stays alive — committing Exclusive clears it via onCommit → setGrab(nullptr).
    // Driven by DrawersContent.needsKeyboardFocus.
    WlrLayershell.keyboardFocus: {
        if (drawersContentLoader.item && drawersContentLoader.item.needsKeyboardFocus)
            return (!MatusLockService.locked && !MatusLockService.lockPending) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

        if (barContentLoader.item && barContentLoader.item.needsKeyboardFocus)
            return WlrKeyboardFocus.OnDemand

        // Popouts need OnDemand even on an empty
        // workspace, otherwise Esc-to-close doesnt work when on empty workspace
        if (MatusOverlays.activePopups > 0)
            return WlrKeyboardFocus.OnDemand

        return WlrKeyboardFocus.None
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // Input mask: capture only the interactive hitboxes from bar + drawers
    // everything else passes through to windows below.
    mask: fullscreenDisabled ? emptyMask : (MatusOverlays.activePopups > 0 ? null : shellMask)

    Behavior on revealOpacity {
        NumberAnimation {
            duration: MatusMotion.durationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveEmphasizedDecel
        }
    }

    Region {
        id: emptyMask

        item: null
    }

    ShellMask {
        id: shellMask

        barContent: barContentLoader.item
        drawersContent: drawersContentLoader.item
    }

    // --- Z-Stack ---
    // z0: full-window hover sink
    MouseArea {
        anchors.fill: parent
        z: 0
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    // z1: shell backgrounds (frame ring + bar/dock/popout surfaces)
    ShellBackgrounds {
        anchors.fill: parent
        z: 1
        opacity: shellWindow.revealOpacity
        targetScreen: shellWindow.shellScreen
        bar: barContentLoader.item
        drawers: drawersContentLoader.item
    }

    // z2: bar content the bar itself
    // Single instance on primary screen.
    // Held until the config is parsed
    Loader {
        id: barContentLoader

        active: shellWindow.isPrimary && MatusConfig.configLoaded
        anchors.fill: parent
        z: 2
        opacity: shellWindow.revealOpacity
        onLoaded: item.shellPanel = shellWindow

        sourceComponent: BarContent {
            anchors.fill: parent
            screen: shellWindow.shellScreen
        }
    }

    // z3: bar widgets, popouts and modals
    // Single instance on primary screen; gated with the bar
    Loader {
        id: overlaysLoader

        active: shellWindow.isPrimary && MatusConfig.configLoaded
        anchors.fill: parent
        z: 3
        opacity: shellWindow.revealOpacity

        sourceComponent: ShellOverlays {
            bar: barContentLoader.item
        }
    }

    // z4: drawers content (dock + launcher)
    // single instance on the primary screen, stacked above the bar for
    // click-priority, gated until config ready
    Loader {
        id: drawersContentLoader

        active: shellWindow.isPrimary && MatusConfig.configLoaded
        anchors.fill: parent
        z: 4
        opacity: shellWindow.revealOpacity
        onLoaded: item.shellPanel = shellWindow

        sourceComponent: DrawersContent {
            anchors.fill: parent
            screen: shellWindow.shellScreen
        }
    }

    // z5: centralised global shortcuts of the unified shell
    // bar, bar widgets and drawers (no visuals)
    Loader {
        id: shortcutsLoader

        active: shellWindow.isPrimary

        sourceComponent: ShellShortcuts {}
    }

    // Service passthrough
    // The idle inhibitor is attatched to the shell window surface
    // So it will inhibit idle when the shell is active, and release when the shell is not active
    IdleInhibitor {
        window: shellWindow
        enabled: shellWindow.isPrimary && MatusIdleService.idleInhibited
    }
}

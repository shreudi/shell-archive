pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Hyprland
import qs.Core
import qs.Modules.Bar
import qs.Modules.Drawers
import qs.Modules.Bar.Popout

// The whole unified shell backgrounds, renders the bar, drawers, popup and frame shape.
Item {
    id: root

    // --- Public API ---
    property var targetScreen: null
    property var bar: null
    property var drawers: null

    // --- Screen & Monitor State ---
    property HyprlandMonitor monitor: targetScreen ? Hyprland.monitorFor(targetScreen) : null
    readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitor ? monitor.name : "")

    // --- Frame Ring Geometry ---
    readonly property int baseThickness: MatusConfig.bar.connectedFrameThickness
    readonly property bool frameRingVisible: MatusConfig.bar.mode === "connected" && !fullscreen

    // In fullscreen: fade in only when bar or drawer is hovered; otherwise full opacity.
    readonly property real hoverProgress: {
        if (!frameRingVisible)
            return 0;

        if (fullscreen) {
            if (barHovered || drawerHovered)
                return Math.max(barRevealProgress, drawerRevealProgress);

            return 0;
        }
        return 1;
    }

    // Top: in hugging mode the bar IS the top frame strip so blend from bar height to base frame.
    readonly property real topThickness: {
        if (root.isHugging && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress + root.baseThickness * root.hoverProgress * (1 - root.barRevealProgress);

        return root.baseThickness * root.hoverProgress;
    }
    readonly property real leftThickness: root.baseThickness * root.hoverProgress
    readonly property real rightThickness: root.baseThickness * root.hoverProgress
    readonly property real bottomThickness: root.baseThickness * root.hoverProgress
    readonly property real innerRadius: {
        if (fullscreen) {
            if (!barHovered && !drawerHovered)
                return 0;

            return MatusConfig.appearance.screenCornerRadius * Math.max(barRevealProgress, drawerRevealProgress);
        }
        return MatusConfig.appearance.screenCornerRadius;
    }

    // --- Bar Geometry Mappings ---
    readonly property bool barHovered: bar && bar.reveal
    readonly property real barRevealProgress: bar ? bar.revealProgress : 1
    readonly property bool hasBar: {
        if (!bar)
            return false;

        if (!bar.screen)
            return true;

        return bar.screen === targetScreen;
    }
    readonly property int barInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property bool isWaterdrop: bar && bar.isWaterdrop
    readonly property bool isHugging: bar && bar.isHugging

    // --- Drawer Geometry Mappings ---
    readonly property bool drawerHovered: drawers && drawers.reveal
    readonly property real drawerRevealProgress: drawerBg.drawerRevealProgress

    // --- Child Objects ---
    Item {
        id: shellBackground

        opacity: MatusConfig.appearance.baseTransparency
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            paddingRect: Qt.rect(0, 0, shellBackground.width, shellBackground.height)
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }

        // === 1. Shell Frame ===
        ShaderEffect {
            id: frameRing

            property real widthPx: width
            property real heightPx: height
            property real topThickness: root.topThickness
            property real bottomThickness: root.bottomThickness
            property real leftThickness: root.leftThickness
            property real rightThickness: root.rightThickness
            property real innerRadius: root.innerRadius
            property real notchW: (root.hasBar && root.isWaterdrop && root.frameRingVisible) ? ((width - 2 * root.barInset) * (MatusConfig.bar.width / 100)) : 0
            property real notchH: (root.hasBar && root.isWaterdrop && root.frameRingVisible) ? (root.barContentHeight * root.barRevealProgress) : 0
            property color frameColor: Theming.surface

            anchors.fill: parent
            visible: root.frameRingVisible
            blending: true
            fragmentShader: Qt.resolvedUrl("../../Shaders/qsb/framering.frag.qsb")
        }

        // === 2. Bar Background ===
        BarBackground {
            bar: root.bar
            targetScreen: root.targetScreen
            frameRingVisible: root.frameRingVisible
            topThickness: root.topThickness
        }

        // === 3. Drawer Background ===
        DrawerBackground {
            id: drawerBg

            drawers: root.drawers
        }

        // === 4. Bar Popout Background ===
        BarPopoutBackground {
            hasBar: root.hasBar
        }

        // === 5. Dock Preview Background ===
        DockPreviewBackground {
            drawers: root.drawers
        }
    }
}

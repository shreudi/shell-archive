pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Hyprland
import qs.Core
import qs.Components.Visual
import qs.Modules.Bar
import qs.Modules.Drawers
import qs.Modules.Bar.Popout

// Fullscreen frame ring background (seamless blur). Hosts the modular bar and
// drawer background components, combining them into one shadowed/blurred layer.
// Caelestia-equivalent: the PanelBg blob layer.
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
    readonly property int baseThickness: MatusConfig.screenFrameThickness
    readonly property bool frameRingVisible: MatusConfig.barMode === "connected" && !fullscreen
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
    // Top: in hugging mode the bar IS the top frame strip — blend from bar height to base ring as bar retracts.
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

            return MatusConfig.screenCornerRadius * Math.max(barRevealProgress, drawerRevealProgress);
        }
        return MatusConfig.screenCornerRadius;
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
    readonly property int barInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property real barTopPad: bar ? bar.topPad : 0
    readonly property real barTranslateY: bar ? bar.revealTranslateY : 0
    readonly property bool isFloat: bar && bar.isFloat
    readonly property bool isWaterdrop: bar && bar.isWaterdrop
    readonly property bool isHugging: bar && bar.isHugging

    // --- Drawer Geometry Mappings ---
    readonly property bool drawerHovered: drawers && drawers.reveal
    readonly property real drawerRevealProgress: drawerBg.drawerRevealProgress

    // --- Child Objects ---
    Item {
        id: shellBackground

        opacity: MatusConfig.baseTransparency
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            paddingRect: Qt.rect(0, 0, shellBackground.width, shellBackground.height)
            shadowEnabled: true
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
            shadowBlur: Theming.shellShadowBlur
            shadowVerticalOffset: Theming.shellShadowOffsetY
            shadowHorizontalOffset: Theming.shellShadowOffsetX
        }

        // === 1. Frame Ring ===
        Rectangle {
            id: frameFill

            anchors.fill: parent
            color: Theming.surfaceContainer
            visible: root.frameRingVisible
            layer.enabled: true

            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: frameMask
                maskInverted: true
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
        }

        Item {
            id: frameMask

            anchors.fill: parent
            visible: false
            layer.enabled: true

            Rectangle {
                x: root.leftThickness
                y: root.topThickness
                width: parent.width - (root.leftThickness + root.rightThickness)
                height: parent.height - (root.topThickness + root.bottomThickness)
                radius: root.innerRadius
                color: "white"
                visible: width > 0 && height > 0
            }

            // Waterdrop notch: punches out the full pill height from the frame ring so no frame pixels
            // bleed behind the pill. Uses conditional size (NOT visible) so the item stays in the
            // render tree — geometry changes propagate through the visible:false parent's layer.
            // A visible:false binding would leave the mask texture stale on startup until a manual property change.
            Rectangle {
                readonly property real pillWidth: (parent.width - 2 * root.barInset) * (MatusConfig.barWidth / 100)
                readonly property bool active: root.hasBar && root.isWaterdrop && root.frameRingVisible
                readonly property real notchW: active ? pillWidth : 0

                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                width: notchW
                height: active ? root.barContentHeight * root.barRevealProgress : 0
                color: "white"
            }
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

        // === 4. Active Popout Background ===
        BarPopoutBackground {
            hasBar: root.hasBar
        }
    }
}

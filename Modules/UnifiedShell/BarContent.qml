pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Modules.Bar.Components as BarComp // scanner anchor: loaded dynamically via MatusBarSection (IGNORE UNUSED IMPORTS)
import qs.Modules.Bar.Widgets as BarWidgets // scanner anchor: `as` prevents MediaPlayer type shadowing (IGNORE UNUSED IMPORTS)

// Bar content rendered on matushell:shell for seamless blur with the frame ring.
// Single instance: gated to the primary screen by the Loader in UnifiedShell.
Item {
    id: root

    // --- Public API ---
    property var shellPanel: null
    property var screen: null

    readonly property alias hoverHitbox: topHoverArea
    readonly property alias bottomHoverHitbox: bottomHoverArea
    readonly property alias contentHitbox: contentArea

    // --- Layout & Geometry ---
    readonly property real topPad: MatusConfig.barMode === "float" ? MatusConfig.barFlatTopMargin : 0
    readonly property real bottomPad: MatusConfig.barMode === "float" ? MatusConfig.barFlatBottomMargin : 0
    readonly property int frameInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0
    readonly property real contentHeight: Theming.barHeight + Theming.barPadding
    readonly property real insetWidth: root.width - 2 * frameInset
    readonly property bool isFlat: MatusConfig.barMode === "float"
    readonly property bool isWaterdrop: MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "waterdrop"
    readonly property bool isFloatingLayout: isFlat || isWaterdrop
    readonly property bool isHugging: MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "hugging"
    readonly property bool mergedWithFrame: (isHugging || isWaterdrop) && frameInset > 0
    readonly property color barColor: Theming.surface
    // barBottomY: Y coordinate of the bar's bottom edge; used by overlays to anchor below the bar.
    readonly property real barBottomY: (mergedWithFrame ? 0 : frameInset) + contentHeight + topPad
    readonly property int barReservationZone: MatusConfig.barAutoHide !== "off" ? -1 : ((mergedWithFrame ? 0 : frameInset) + contentHeight + topPad + bottomPad)

    // --- Screen & Monitor State ---
    readonly property HyprlandMonitor monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitor ? monitor.name : "")
    readonly property bool effectiveAutoHide: fullscreen || MatusConfig.barAutoHide === "always" || (MatusConfig.barAutoHide === "smart" && hasWindows)

    readonly property string visibleSpecialWsName: {
        if (!monitor || !monitor.lastIpcObject)
            return "";

        let sp = monitor.lastIpcObject.specialWorkspace;
        return (sp && sp.name) ? sp.name : "";
    }
    readonly property var specialWorkspace: {
        if (visibleSpecialWsName === "")
            return null;

        let ws = Hyprland.workspaces.values;
        for (let i = 0; i < ws.length; i++)
            if (ws[i].name === visibleSpecialWsName)
                return ws[i];
        return null;
    }
    readonly property bool hasWindows: {
        if (specialWorkspace)
            return specialWorkspace.toplevels.values.length > 0;

        return (monitor && monitor.activeWorkspace) ? monitor.activeWorkspace.toplevels.values.length > 0 : false;
    }

    // --- Reveal & Motion State ---
    readonly property bool hoverZoneActive: effectiveAutoHide && !fullscreen
    property real revealProgress: 1
    readonly property bool reveal: !effectiveAutoHide || (hoverZoneActive && (topHoverZone.hovered || contentHoverZone.hovered || bottomHoverZone.hovered)) || MatusOverlays.activePopups > 0
    readonly property real revealTranslateY: (1 - Math.min(1, revealProgress)) * -(root.contentHeight + root.topPad + Math.round(10 * Theming.paddingMultiplier))
    // barContentHeight: animated alias for height-tracking connections in ScreenFrameContent
    property real barContentHeight: contentHeight

    // --- Functions ---
    function getSectionAnchorX(section, panelWidth, overshootBuffer) {
        var barW = isFloatingLayout ? (insetWidth * MatusConfig.barWidth / 100) : insetWidth;
        var barLeft = isFloatingLayout ? ((root.width - barW) / 2) : frameInset;
        var contentLeft = barLeft + Theming.barPadding;
        var contentRight = barLeft + barW - Theming.barPadding;
        var contentCenter = barLeft + barW / 2;
        if (section === "right")
            return Math.max(Theming.barPadding, contentRight - panelWidth - overshootBuffer);
        else if (section === "middle")
            return Math.max(Theming.barPadding, contentCenter - panelWidth / 2 - overshootBuffer);
        else
            return contentLeft;
    }

    function getSectionForWidget(widgetId) {
        if (MatusConfig.barLeftLayout.indexOf(widgetId) >= 0)
            return "left";

        if (MatusConfig.barMiddleLayout.indexOf(widgetId) >= 0)
            return "middle";

        if (MatusConfig.barRightLayout.indexOf(widgetId) >= 0)
            return "right";

        return "right";
    }

    function getWidgetUrl(widgetId) {
        var formatted = widgetId.charAt(0).toUpperCase() + widgetId.slice(1);
        return Qt.resolvedUrl("../Bar/Widgets/" + formatted + ".qml");
    }

    function isWidgetVisible(widgetId) {
        switch (widgetId) {
        case "powerProfileToggle":
            return MatusBatteryService.isPresent || MatusPowerProfileService.available;
        case "themeToggle":
            return !MatusConfig.useCustomGenerator;
        case "audioVisualizer":
            return MatusAudioService.hasOutput;
        default:
            return true;
        }
    }

    anchors.fill: parent
    z: 2

    onRevealChanged: {
        revealProgress = reveal ? 1 : 0;
    }

    Component.onCompleted: {
        MatusOverlays.barContent = root;
    }

    // --- Child Objects ---
    // Top edge hover zone — triggers bar reveal when auto-hide is active.
    // Sized to stop exactly where contentArea starts (no overlap with widgets below).
    Item {
        id: topHoverArea

        visible: root.hoverZoneActive
        z: 9999
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: (root.mergedWithFrame ? 0 : root.frameInset) + root.topPad + Math.floor(Theming.barPadding / 2)

        HoverHandler {
            id: topHoverZone
        }
    }

    // Bottom buffer zone — prevents bar from collapsing if cursor drifts below bar buttons.
    Item {
        id: bottomHoverArea

        visible: root.hoverZoneActive && root.reveal
        z: 9999
        anchors.top: contentArea.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: Theming.barHeight * 2

        HoverHandler {
            id: bottomHoverZone
        }
    }

    Item {
        id: contentArea

        visible: !root.effectiveAutoHide || root.reveal || root.revealProgress > 0
        anchors.top: parent.top
        anchors.topMargin: (root.mergedWithFrame ? 0 : root.frameInset) + root.topPad + Math.floor(Theming.barPadding / 2)
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.isFloatingLayout ? (root.insetWidth * (MatusConfig.barWidth / 100) - 2 * Theming.barPadding) : (root.insetWidth - 2 * Theming.barPadding)
        height: Theming.barHeight

        Item {
            id: contentSlide

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: parent.width
            height: parent.height
            clip: false

            Item {
                id: contentLayout

                width: parent.width
                height: contentArea.height
                y: root.revealTranslateY

                HoverHandler {
                    id: contentHoverZone
                }

                MatusBarSection {
                    barWindow: root
                    layout: MatusConfig.barLeftLayout
                    anchors.left: parent.left
                    anchors.leftMargin: Theming.spacingMd
                    anchors.verticalCenter: parent.verticalCenter
                }

                MatusBarSection {
                    barWindow: root
                    layout: MatusConfig.barMiddleLayout
                    pinCenterWidget: true
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                }

                MatusBarSection {
                    barWindow: root
                    layout: MatusConfig.barRightLayout
                    anchors.right: parent.right
                    anchors.rightMargin: Theming.spacingMd
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    IdleInhibitor {
        window: root.shellPanel
        enabled: MatusIdleService.idleInhibited
    }

    Connections {
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2")
                specialWsDebounce.schedule();
        }

        target: Hyprland
        enabled: MatusConfig.barAutoHide === "smart"
    }

    MatusDebounce {
        id: specialWsDebounce

        interval: 150
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
        }
    }

    Behavior on revealProgress {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultEffects
        }
    }
}

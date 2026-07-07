pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Modules.Bar.Components as BarComp // scanner anchor: loaded dynamically via MatusBarSection (IGNORE UNUSED IMPORTS)
import qs.Modules.Bar.Widgets as BarWidgets // scanner anchor: `as` prevents MediaPlayer type shadowing (IGNORE UNUSED IMPORTS)

// Bar content migrated from a standalone PanelWindow into the unified shell
// surface. Renders on "matushell:shell" for seamless blur with the frame ring.
// Single instance: gated to the primary screen by the Loader in UnifiedShell.
Item {
    id: root

    // --- Public API & Aliases ---
    property var shellPanel: null
    property var screen: null

    readonly property alias hoverHitbox: topHoverArea
    readonly property alias bottomHoverHitbox: bottomHoverArea
    readonly property alias contentHitbox: contentArea

    // --- Layout & Mode Settings ---
    readonly property real bulge: 0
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
    readonly property real barShapeWidth: root.insetWidth * (MatusConfig.barWidth / 100)
    property real barContentHeight: contentHeight
    readonly property real barBottomY: (mergedWithFrame ? 0 : frameInset) + contentHeight + topPad
    readonly property int barReservationZone: MatusConfig.barAutoHide !== "off" ? -1 : ((mergedWithFrame ? 0 : frameInset) + contentHeight + topPad + bottomPad)

    // --- Private Workspace & Monitor State ---
    readonly property HyprlandMonitor _monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property bool _fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, _monitor ? _monitor.name : "")
    readonly property bool effectiveAutoHide: _fullscreen || MatusConfig.barAutoHide === "always" || (MatusConfig.barAutoHide === "smart" && _hasWindows)

    readonly property string _visibleSpecialWsName: {
        if (!_monitor || !_monitor.lastIpcObject)
            return "";

        let sp = _monitor.lastIpcObject.specialWorkspace;
        return (sp && sp.name) ? sp.name : "";
    }
    readonly property var _specialWorkspace: {
        if (_visibleSpecialWsName === "")
            return null;

        let ws = Hyprland.workspaces.values;
        for (let i = 0; i < ws.length; i++)
            if (ws[i].name === _visibleSpecialWsName)
                return ws[i];
        return null;
    }
    readonly property bool _hasWindows: {
        if (_specialWorkspace)
            return _specialWorkspace.toplevels.values.length > 0;

        return (_monitor && _monitor.activeWorkspace) ? _monitor.activeWorkspace.toplevels.values.length > 0 : false;
    }

    // --- Reveal & Motion State ---
    readonly property bool hoverZoneActive: effectiveAutoHide && !_fullscreen
    property real revealProgress: 1
    readonly property bool reveal: !effectiveAutoHide || (hoverZoneActive && (topHoverZone.hovered || contentHoverZone.hovered || bottomHoverZone.hovered)) || MatusOverlays.activePopups > 0
    readonly property real revealTranslateY: (1 - Math.min(1, revealProgress)) * -(root.contentHeight + root.bulge + root.topPad + 10)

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
        default:
            return true;
        }
    }

    // --- Event Handlers & Connections ---
    onRevealChanged: {
        revealProgress = reveal ? 1 : 0;
    }

    Component.onCompleted: {
        MatusOverlays.barContent = root;
    }

    anchors.fill: parent
    z: 2

    // --- Child Components ---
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
                _specialWsDebounce.schedule();
        }

        target: Hyprland
        enabled: MatusConfig.barAutoHide === "smart"
    }

    MatusDebounce {
        id: _specialWsDebounce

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

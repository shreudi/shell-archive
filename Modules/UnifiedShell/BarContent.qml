pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Components.Overlays
import qs.Modules.ControlCenter
import qs.Modules.MediaPlayer
import qs.Modules.Notifications
import qs.Modules.PowerMenu
import qs.Modules.PowerProfile
import qs.Modules.Settings
import qs.Modules.Wallpaper
import qs.Modules.Bar.Components as BarComp // scanner anchor: loaded dynamically via MatusBarSection (IGNORE UNUSED IMPORTS)
import qs.Modules.Bar.Widgets as BarWidgets // scanner anchor: `as` prevents MediaPlayer type shadowing (IGNORE UNUSED IMPORTS)

// Bar content migrated from a standalone PanelWindow into the unified shell
// surface. Renders on "matushell:shell" for seamless blur with the frame ring.
// Single instance: gated to the primary screen by the Loader in UnifiedShell.
Item {
    id: root

    // Unified panel this content lives in (for IdleInhibitor.window) and its screen.
    property var shellPanel: null
    property var screen: null
    // Hitboxes exposed for the unified panel's input mask (Region { item: ... }).
    readonly property alias hoverHitbox: topHoverArea
    readonly property alias bottomHoverHitbox: bottomHoverArea
    readonly property alias contentHitbox: contentArea
    // --- Geometry and mode properties ---
    readonly property real _bulge: 0
    readonly property real _topPad: MatusConfig.barMode === "float" ? MatusConfig.barFlatTopMargin : 0
    readonly property real _bottomPad: MatusConfig.barMode === "float" ? MatusConfig.barFlatBottomMargin : 0
    readonly property int _frameInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0
    readonly property real _contentHeight: Theming.barHeight + Theming.barPadding
    readonly property real _insetWidth: root.width - 2 * _frameInset
    readonly property bool _isFlat: MatusConfig.barMode === "float"
    readonly property bool _isWaterdrop: MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "waterdrop"
    readonly property bool _isFloatingLayout: _isFlat || _isWaterdrop
    readonly property bool _isHugging: MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "hugging"
    // True when the bar merges into the frame ring (frame on + containBar):
    // the bar IS the top of the frame, so content/reservation drop the _frameInset gap.
    readonly property bool _mergedWithFrame: (_isHugging || _isWaterdrop) && _frameInset > 0
    readonly property color _barColor: Theming.surface
    readonly property real _barShapeWidth: root._insetWidth * (MatusConfig.barWidth / 100)
    property real barContentHeight: _contentHeight
    readonly property real barBottomY: (_mergedWithFrame ? 0 : _frameInset) + _contentHeight + _topPad
    // Pixels to reserve at the top of the screen so windows don't slide under the bar.
    readonly property int barReservationZone: MatusConfig.barAutoHide !== "off" ? -1 : ((_mergedWithFrame ? 0 : _frameInset) + _contentHeight + _topPad + _bottomPad)
    // Fullscreen forces auto-hide behavior regardless of user setting —
    // bar must retract so fullscreen windows use the full screen.
    readonly property HyprlandMonitor _monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property bool _fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, _monitor ? _monitor.name : "")
    readonly property bool effectiveAutoHide: _fullscreen || MatusConfig.barAutoHide === "always" || (MatusConfig.barAutoHide === "smart" && _hasWindows)
    // --- Smart auto-hide workspace detection (mirrors Dock.qml pattern) ---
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
    readonly property bool hoverZoneActive: effectiveAutoHide && !_fullscreen
    property real revealProgress: 1
    readonly property bool reveal: !effectiveAutoHide || (hoverZoneActive && (topHoverZone.hovered || contentHoverZone.hovered || bottomHoverZone.hovered)) || MatusOverlays.activePopups > 0
    readonly property real _revealTranslateY: (1 - Math.min(1, revealProgress)) * -(root._contentHeight + root._bulge + root._topPad + 10)

    // Returns the left margin for a panel anchored to a bar section, in unified-panel
    // (full-screen) coordinates. The old bar window was inset by _frameInset; now content
    // centers on the full screen and the left edge offset is _frameInset for connected mode.
    function getSectionAnchorX(section, panelWidth, overshootBuffer) {
        var barW = _isFloatingLayout ? (_insetWidth * MatusConfig.barWidth / 100) : _insetWidth;
        var barLeft = _isFloatingLayout ? ((root.width - barW) / 2) : _frameInset;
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

    // Returns which bar section a widget ID currently occupies, or "right" as fallback.
    function getSectionForWidget(widgetId) {
        if (MatusConfig.barLeftLayout.indexOf(widgetId) >= 0)
            return "left";

        if (MatusConfig.barMiddleLayout.indexOf(widgetId) >= 0)
            return "middle";

        if (MatusConfig.barRightLayout.indexOf(widgetId) >= 0)
            return "right";

        return "right";
    }

    // Converts a widget ID (e.g. "clock") to a resolved file URL ("../Bar/Widgets/Clock.qml")
    function getWidgetUrl(widgetId) {
        var formatted = widgetId.charAt(0).toUpperCase() + widgetId.slice(1);
        return Qt.resolvedUrl("../Bar/Widgets/" + formatted + ".qml");
    }

    // Returns whether a widget should be loaded in the bar.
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

    onRevealChanged: {
        revealProgress = reveal ? 1 : 0;
    }
    Component.onCompleted: {
        MatusOverlays.barContent = root;
    }
    anchors.fill: parent
    z: 2

    Item {
        id: topHoverArea

        visible: root.hoverZoneActive
        z: 9999
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        // Covers only the gap between screen top and contentArea — prevents overlap
        // with widget MouseAreas whose hover this HoverHandler would shadow at z:9999.
        height: (root._mergedWithFrame ? 0 : root._frameInset) + root._topPad + Math.floor(Theming.barPadding / 2)

        HoverHandler {
            id: topHoverZone
        }
    }

    // Buffer below the bar content — only active when the bar is already
    // revealed. Prevents accidental close when the mouse drifts slightly
    // past the content edge. Independent of the hidden-bar top hover zone.
    Item {
        id: bottomHoverArea

        visible: root.hoverZoneActive && root.reveal
        z: 9999
        anchors.top: contentArea.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: Theming.barHeight * 2 // make it twice the bar height so no accidental close

        HoverHandler {
            id: bottomHoverZone
        }
    }

    // --- Control Center: directly instantiated for compositor surface pre-registration ---
    ControlCenter {
        id: controlCenter

        barWindow: root
        settingsToggleFn: () => {
            return settingsLoader.toggle();
        }
    }

    NotificationPopups {
        id: notifications

        barWindow: root
    }

    // Lazy Load Notification Panel
    MatusLazyLoader {
        id: notificationPanelLoader

        sourceComponent: NotificationPanel {
            barWindow: root
        }
    }

    // Lazy Load Power Profile
    MatusLazyLoader {
        id: powerProfileLoader

        sourceComponent: PowerProfile {
            barWindow: root
        }
    }

    // Lazy Load Media Player
    MatusLazyLoader {
        id: mediaPlayerLoader

        sourceComponent: MediaPlayer {
            barWindow: root
        }
    }

    // Lazy Load Power Menu
    MatusLazyLoader {
        id: powerMenuLoader

        sourceComponent: PowerMenu {
            barWindow: root
        }
    }

    // Lazy Load Settings
    MatusLazyLoader {
        id: settingsLoader

        sourceComponent: Settings {
            barWindow: root
        }
    }

    // Lazy Load Wallpaper Picker
    MatusLazyLoader {
        id: wallpaperPickerLoader

        sourceComponent: WallpaperPicker {
            barWindow: root
        }
    }

    // --- Widget content area (placed above the background) ---
    // Single instance, positioned dynamically per mode
    // Bar backgrounds are rendered on the unified ScreenFrame surface for seamless blur
    // contentArea is the mask anchor for the Wayland input region (Region { item: contentArea }).
    // Region tracks x/y/w/h but NOT transformChanged, so the reveal Translate lives on the
    // inner wrapper — keeping the mask anchor at a stable position across reveal animations.
    Item {
        id: contentArea

        // Clear widget MouseArea hover/press states when bar is fully hidden.
        visible: !root.effectiveAutoHide || root.reveal || root.revealProgress > 0
        anchors.top: parent.top
        // needs to add the frameInset+topPad so flat/waterdrop content is pushed down below
        // the frame ring. Connected+contained drops the gap — the bar fills from the top.
        anchors.topMargin: (root._mergedWithFrame ? 0 : root._frameInset) + root._topPad + Math.floor(Theming.barPadding / 2)
        anchors.horizontalCenter: parent.horizontalCenter
        width: root._isFloatingLayout ? (root._insetWidth * (MatusConfig.barWidth / 100) - 2 * Theming.barPadding) : (root._insetWidth - 2 * Theming.barPadding)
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
                y: root._revealTranslateY

                HoverHandler {
                    id: contentHoverZone
                }

                // Left section — widgets anchored to the left edge
                MatusBarSection {
                    barWindow: root
                    layout: MatusConfig.barLeftLayout
                    anchors.left: parent.left
                    anchors.leftMargin: Theming.spacingMd
                    anchors.verticalCenter: parent.verticalCenter
                }

                // Middle section — widgets centered horizontally
                MatusBarSection {
                    barWindow: root
                    layout: MatusConfig.barMiddleLayout
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                }

                // Right section — widgets anchored to the right edge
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

    // --- Service references (startup + idle) ---
    IdleInhibitor {
        window: root.shellPanel
        // Reference MatusIdleService to ensure it starts at startup
        enabled: MatusIdleService.idleInhibited
    }

    // Refresh monitor/workspace IPC when special workspaces toggle during
    // smart auto-hide (Hyprland fires activespecial in bursts).
    Connections {
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2")
                _specialWsDebounce.schedule();
        }

        enabled: MatusConfig.barAutoHide === "smart"
        target: Hyprland
    }

    MatusDebounce {
        id: _specialWsDebounce

        interval: 150
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
        }
    }

    // --- Global overlays listener ---
    Connections {
        function onToggleControlCenter() {
            controlCenter.toggle();
        }

        function onToggleSettings() {
            settingsLoader.toggle();
        }

        function onTogglePowerMenu() {
            powerMenuLoader.toggle();
        }

        function onToggleNotifications() {
            notificationPanelLoader.toggle();
        }

        function onToggleMediaPlayer() {
            mediaPlayerLoader.toggle();
        }

        function onTogglePowerProfile() {
            powerProfileLoader.toggle();
        }

        function onToggleWallpaperPicker() {
            wallpaperPickerLoader.toggle();
        }

        target: MatusOverlays
    }

    // --- Global shortcuts ---
    GlobalShortcut {
        appid: "matushell"
        name: "settings"
        description: "Toggle settings panel"
        onPressed: MatusOverlays.toggleSettings()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "notifications"
        description: "Toggle notification panel"
        onPressed: MatusOverlays.toggleNotifications()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "controlCenter"
        description: "Toggle control center"
        onPressed: MatusOverlays.toggleControlCenter()
    }

    // ponytail: GlobalShortcut lacks an 'enabled' property. Wrap in a Loader to
    // dynamically register/unregister it based on whether we use the custom generator.
    Loader {
        active: !MatusConfig.useCustomGenerator
        sourceComponent: GlobalShortcut {
            appid: "matushell"
            name: "themeToggle"
            description: "Toggle light/dark theme"
            onPressed: Theming.toggleTheme()
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "toggleDnd"
        description: "Toggle Do Not Disturb"
        onPressed: MatusNotificationService.toggleDnd()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "powerMenu"
        description: "Toggle power menu"
        onPressed: MatusOverlays.togglePowerMenu()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "mediaPlayer"
        description: "Toggle media player"
        onPressed: MatusOverlays.toggleMediaPlayer()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "colorPicker"
        description: "Pick a screen color with hyprpicker"
        onPressed: MatusOverlays.pickColor()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "wallpaperPicker"
        description: "Toggle wallpaper picker"
        onPressed: MatusOverlays.toggleWallpaperPicker()
    }

    Behavior on revealProgress {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            // dont use any overshoot
            easing.bezierCurve: Theming.motionCurveDefaultEffects
        }
    }
}

import "../ControlCenter"
import "../MediaPlayer"
import "../Notifications"
import "../PowerMenu"
import "../PowerProfile"
import "../Settings"
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components

PanelWindow {
    // --- Panel anchor helpers (used by ControlCenter, NotificationPanel) ---
    // --- Bar widget loading ---
    // --- Sub-panels (always-instantiated, positioned relative to the bar) ---
    // --- Lazy-loaded panels (PowerMenu, Settings) ---
    // --- Bar backgrounds ---

    id: root

    // --- Geometry and mode properties ---
    property bool debugEnabled: true
    readonly property real _bulge: MatusConfig.barMode === "hugging" ? MatusConfig.barHuggingStrength : 0
    readonly property real _topPad: MatusConfig.barMode === "flat" ? MatusConfig.barFlatTopMargin : 0
    readonly property real _bottomPad: MatusConfig.barMode === "flat" ? MatusConfig.barFlatBottomMargin : 0
    readonly property int _frameInset: MatusConfig.screenFrameMode !== 0 ? MatusConfig.screenFrameThickness : 0
    readonly property real _contentHeight: Theming.barHeight + Theming.barPadding
    readonly property bool _isFlat: MatusConfig.barMode === "flat"
    readonly property bool _isWaterdrop: MatusConfig.barMode === "waterdrop"
    readonly property bool _isFloatingLayout: _isFlat || _isWaterdrop
    readonly property bool _isHugging: MatusConfig.barMode === "hugging"
    readonly property color _barColor: Theming.surface
    property real barContentHeight: _contentHeight
    readonly property real barBottomY: _contentHeight + _topPad + _frameInset
    
    property real revealProgress: 1.0
    readonly property bool reveal: !MatusConfig.barAutoHide || topHoverZone.hovered || contentHoverZone.hovered || MatusOverlays.activePopups > 0
    readonly property real _revealTranslateY: (1.0 - Math.min(1.0, revealProgress)) * -(root._contentHeight + root._bulge + root._topPad + 10)

    // OSD reference (passed from shell.qml) for bar widgets that need transient feedback
    property var osd: null

    // Returns the WlrLayershell left margin for a panel anchored to a bar section.
    // The panel window is wider than the visible panel by `overshootBuffer` on one side:
    //   right → buffer on left side of window (panel bounces rightward)
    //   left  → buffer on right side of window (panel bounces leftward)
    //   middle→ buffer on both sides (panel bounces outward from center)
    // `panelWidth` is the visible panel width (the caller's popupWidth/panelWidth).
    // The returned margin positions the **window's** left edge so the visible panel
    // aligns flush with the bar section's anchor point.
    function getSectionAnchorX(section, panelWidth, overshootBuffer) {
        var barW = _isFloatingLayout ? (width * MatusConfig.barWidth / 100) : width;
        var barLeft = (_isFloatingLayout ? ((width - barW) / 2) : 0) + _frameInset;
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
    // Panels call this in open() to anchor themselves relative to their toggle widget's section.
    function getSectionForWidget(widgetId) {
        if (MatusConfig.barLeftLayout.indexOf(widgetId) >= 0)
            return "left";

        if (MatusConfig.barMiddleLayout.indexOf(widgetId) >= 0)
            return "middle";

        if (MatusConfig.barRightLayout.indexOf(widgetId) >= 0)
            return "right";

        return "right";
    }

    // Converts a widget ID (e.g. "clock") to a resolved file URL ("Widgets/Clock.qml")
    function getWidgetUrl(widgetId) {
        var formatted = widgetId.charAt(0).toUpperCase() + widgetId.slice(1);
        return Qt.resolvedUrl("Widgets/" + formatted + ".qml");
    }

    // Returns whether a widget should be loaded in the bar.
    // Widgets that depend on hardware capabilities (battery, power profile) are
    // hidden when the hardware isn't available, avoiding unnecessary instantiation.
    function isWidgetVisible(widgetId) {
        // mediaPlayer always loads — it shows an empty state when no player is active

        switch (widgetId) {
        case "powerProfileToggle":
            return MatusBatteryService.isPresent || MatusPowerProfileService.available;
        default:
            return true;
        }
    }

    onRevealChanged: {
        revealProgress = reveal ? 1.0 : 0.0;
    }

    // --- PanelWindow configuration ---
    WlrLayershell.namespace: "matushell:bar"
    WlrLayershell.margins.top: _frameInset
    WlrLayershell.margins.left: _frameInset
    WlrLayershell.margins.right: _frameInset
    color: "transparent"
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: _contentHeight + _bulge + _topPad + _bottomPad + 20 // Added 20px for shadow bleed
    exclusiveZone: MatusConfig.barAutoHide ? -1 : (_frameInset + _contentHeight + _topPad + _bottomPad)

    // add some mask region so click through works on the curved corners in hugging mode, and the area below the bar in flat mode
    mask: Region {
        Region { item: topHoverArea }

        // Flat mode mask: flat bar rect with radius
        // Expanded to include the shadow drop
        Region {
            x: root._isFlat ? ((root.width - flatBgWrapper.width) / 2) - 10 : 0
            y: (root._isFlat ? MatusConfig.barFlatTopMargin - 10 : 0) + root._revealTranslateY
            width: root._isFlat ? flatBgWrapper.width + 20 : 0
            height: root._isFlat ? flatBgWrapper.height + 20 : 0
            radius: MatusConfig.barFlatRadius
        }

        // Waterdrop mode mask
        Region {
            x: root._isWaterdrop ? ((root.width - waterdropBgWrapper.width) / 2) - (root._contentHeight / 2) - 10 : 0
            y: root._revealTranslateY
            width: root._isWaterdrop ? waterdropBgWrapper.width + root._contentHeight + 20 : 0
            height: root._isWaterdrop ? waterdropBgWrapper.height + 20 : 0
        }

        // Hugging mode mask: main bar rect
        Region {
            x: 0
            y: root._revealTranslateY
            width: root._isHugging ? root.width : 0
            height: root._isHugging ? root._contentHeight + 10 : 0
        }

        // Left corner (hugging mode)
        Region {
            x: 0
            y: root._contentHeight + root._revealTranslateY
            width: root._isHugging ? root._bulge + 10 : 0
            height: root._isHugging ? root._bulge + 10 : 0

            Region {
                x: 0
                y: root._contentHeight + root._revealTranslateY
                width: root._isHugging ? 2 * root._bulge : 0
                height: root._isHugging ? 2 * root._bulge : 0
                shape: RegionShape.Ellipse
                intersection: Intersection.Subtract
            }
        }

        // Right corner (hugging mode)
        Region {
            x: root.width - root._bulge - 10
            y: root._contentHeight + root._revealTranslateY
            width: root._isHugging ? root._bulge + 10 : 0
            height: root._isHugging ? root._bulge + 10 : 0

            Region {
                x: root.width - 2 * root._bulge
                y: root._contentHeight + root._revealTranslateY
                width: root._isHugging ? 2 * root._bulge : 0
                height: root._isHugging ? 2 * root._bulge : 0
                shape: RegionShape.Ellipse
                intersection: Intersection.Subtract
            }
        }
    }

    Behavior on revealProgress {
        NumberAnimation {
            duration: Theming.motionDurationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
        }
    }

    Item {
        id: topHoverArea

        visible: MatusConfig.barAutoHide
        z: 9999
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 20

        HoverHandler {
            id: topHoverZone
        }
    }

    // --- Control Center is NOT Lazy Loaded so services are available immediately ---
    // Since control center holds references to various services (wifi, bluetooth, brightness, nightlight, pipewire audios)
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

    NotificationPanel {
        id: notificationPanel

        barWindow: root
    }

    PowerProfile {
        id: powerProfile

        barWindow: root
    }

    MediaPlayer {
        id: mediaPlayer

        barWindow: root
    }

    // Lazy Load Power Menu
    Loader {
        id: powerMenuLoader

        property bool _pendingToggle: false

        function toggle() {
            if (!active) {
                _pendingToggle = true;
                active = true;
            } else if (item) {
                item.toggle();
            }
        }

        active: false
        onLoaded: {
            if (_pendingToggle) {
                _pendingToggle = false;
                _powerMenuInitTimer.start();
            }
        }

        sourceComponent: PowerMenu {
            barWindow: root
        }

        Timer {
            id: _powerMenuInitTimer

            interval: 100
            onTriggered: {
                if (powerMenuLoader.item)
                    powerMenuLoader.item.toggle();
            }
        }
    }

    // Lazy Load Settings
    Loader {
        id: settingsLoader

        property bool _pendingToggle: false

        function toggle() {
            if (!active) {
                _pendingToggle = true;
                active = true;
            } else if (item) {
                item.toggle();
            }
        }

        active: false
        onLoaded: {
            if (_pendingToggle) {
                _pendingToggle = false;
                _settingsInitTimer.start();
            }
        }

        sourceComponent: Settings {
            barWindow: root
        }

        Timer {
            id: _settingsInitTimer

            interval: 100
            onTriggered: {
                if (settingsLoader.item)
                    settingsLoader.item.toggle();
            }
        }
    }

    // Flat mode: centered rectangle with configurable width, top margin, and rounded corners
    Item {
        id: flatBgWrapper

        visible: root._isFlat
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: MatusConfig.barFlatTopMargin
        width: root.width * (MatusConfig.barWidth / 100)
        height: root._contentHeight
        opacity: MatusConfig.baseTransparency
        transform: Translate { y: root._revealTranslateY }

        Rectangle {
            id: flatBg

            anchors.fill: parent
            radius: MatusConfig.barFlatRadius
            color: root._barColor
            layer.enabled: true
            layer.smooth: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 1.0
                shadowColor: Qt.rgba(0, 0, 0, 0.5)
                shadowVerticalOffset: 0
                shadowHorizontalOffset: 0
            }
        }
    }

    // Waterdrop mode: centered pill attached to the top bezel with bridging corners
    Item {
        id: waterdropBgWrapper

        visible: root._isWaterdrop
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.width * (MatusConfig.barWidth / 100)
        height: root._contentHeight
        opacity: MatusConfig.baseTransparency
        transform: Translate { y: root._revealTranslateY }

        Item {
            id: waterdropBgGroup

            anchors.fill: parent
            layer.enabled: true
            layer.smooth: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 1.0
                shadowColor: Qt.rgba(0, 0, 0, 0.5)
                shadowVerticalOffset: 0
                shadowHorizontalOffset: 0
            }

            Rectangle {
                id: waterdropPill

                anchors.fill: parent
                radius: height / 2
                color: root._barColor
            }

            // Flattener to connect the pill flush with the top bezel
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: parent.height / 2
                color: root._barColor
            }

            // Left corner concave swoop
            RoundCorner {
                anchors.top: parent.top
                anchors.right: parent.left
                implicitSize: waterdropPill.radius
                corner: RoundCorner.CornerEnum.TopRight
                color: root._barColor
            }

            // Right corner concave swoop
            RoundCorner {
                anchors.top: parent.top
                anchors.left: parent.right
                implicitSize: waterdropPill.radius
                corner: RoundCorner.CornerEnum.TopLeft
                color: root._barColor
            }
        }
    }

    // Hugging mode: full-width flat bar + corner decorators composited as one shadowed unit
    Item {
        visible: root._isHugging
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root._contentHeight + root._bulge
        opacity: MatusConfig.baseTransparency
        transform: Translate { y: root._revealTranslateY }

        Item {
            id: huggingBgGroup

            anchors.fill: parent
            layer.enabled: true
            layer.smooth: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 1.0
                shadowColor: Qt.rgba(0, 0, 0, 0.5)
                shadowVerticalOffset: 0
                shadowHorizontalOffset: 0
            }

            Rectangle {
                id: huggingBg

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: root._contentHeight
                color: root._barColor
            }

            // Hugging mode: jelly-drop quarter-circle decorators at screen-edge corners
            RoundCorner {
                anchors.top: huggingBg.bottom
                anchors.left: parent.left
                implicitSize: root._bulge
                color: root._barColor
                corner: RoundCorner.CornerEnum.TopLeft
            }

            // Hugging mode: jelly-drop quarter-circle decorators at screen-edge corners
            RoundCorner {
                anchors.top: huggingBg.bottom
                anchors.right: parent.right
                implicitSize: root._bulge
                color: root._barColor
                corner: RoundCorner.CornerEnum.TopRight
            }
        }
    }

    // --- Widget content area (placed above the background) ---
    // Single instance, positioned dynamically per mode
    Item {
        id: contentArea

        // Clear widget MouseArea hover/press states when bar is fully hidden.
        // transform: Translate moves visuals only, not logical geometry —
        // MouseArea.containsMouse gets orphaned without this visibility toggle.
        visible: !MatusConfig.barAutoHide || root.reveal || root.revealProgress > 0
        anchors.top: parent.top
        // needs to add the topPad so flat mode content is pushed down to match the bulge+topPad height of hugging mode
        anchors.topMargin: root._topPad + Math.floor(Theming.barPadding / 2)
        anchors.horizontalCenter: parent.horizontalCenter
        width: root._isFloatingLayout ? (root.width * (MatusConfig.barWidth / 100) - 2 * Theming.barPadding) : (root.width - 2 * Theming.barPadding)
        height: Theming.barHeight
        transform: Translate { y: root._revealTranslateY }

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

    // --- Service references (startup + idle) ---
    IdleInhibitor {
        window: root
        // Reference MatusIdleService to ensure it starts at startup
        enabled: MatusIdleService.idleInhibited
    }

    // --- Global overlays listener ---
    Connections {
        function onToggleControlCenter() { controlCenter.toggle() }
        function onToggleSettings() { settingsLoader.toggle() }
        function onTogglePowerMenu() { powerMenuLoader.toggle() }
        function onToggleNotifications() { notificationPanel.toggle() }
        function onToggleMediaPlayer() { mediaPlayer.toggle() }
        function onTogglePowerProfile() { powerProfile.toggle() }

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

    GlobalShortcut {
        appid: "matushell"
        name: "themeToggle"
        description: "Toggle light/dark theme"
        onPressed: Theming.toggleTheme()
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
}

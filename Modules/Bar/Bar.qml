import "../ControlCenter"
import "../MediaPlayer"
import "../Notifications"
import "../PowerMenu"
import "../PowerProfile"
import "../Settings"
import QtQuick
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
    readonly property real _contentHeight: Theming.barHeight + Theming.barPadding
    readonly property bool _isFlat: MatusConfig.barMode !== "hugging"
    readonly property color _barColor: Theming.withAlpha(Theming.surface, MatusConfig.barTransparency)
    property real barContentHeight: _contentHeight
    readonly property real barBottomY: _contentHeight + _topPad
    // OSD reference (passed from shell.qml) for bar widgets that need transient feedback
    property var osd: null
    // Reference to the color picker widget, set when it loads (used by its GlobalShortcut)
    property var colorPickerWidget: null

    // Returns the WlrLayershell left margin for a panel anchored to a bar section.
    // The panel window is wider than the visible panel by `overshootBuffer` on one side:
    //   right → buffer on left side of window (panel bounces rightward)
    //   left  → buffer on right side of window (panel bounces leftward)
    //   middle→ buffer on both sides (panel bounces outward from center)
    // `panelWidth` is the visible panel width (the caller's popupWidth/panelWidth).
    // The returned margin positions the **window's** left edge so the visible panel
    // aligns flush with the bar section's anchor point.
    function getSectionAnchorX(section, panelWidth, overshootBuffer) {
        var barW = _isFlat ? (width * MatusConfig.barWidth / 100) : width;
        var barLeft = _isFlat ? ((width - barW) / 2) : 0;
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

    // Injects external references (controlCenter, notificationPanel, etc.) into a loaded widget
    function wireWidgetProps(widget, widgetId) {
        if (!widget)
            return ;

        switch (widgetId) {
        case "controlCenterToggle":
            if (widget.controlCenter !== undefined)
                widget.controlCenter = controlCenter;

            break;
        case "notificationToggle":
            if (widget.notificationPanel !== undefined)
                widget.notificationPanel = notificationPanel;

            break;
        case "powerMenuToggle":
            if (widget.powerMenuLoader !== undefined)
                widget.powerMenuLoader = powerMenuLoader;

            break;
        case "settingsToggle":
            if (widget.settingsLoader !== undefined)
                widget.settingsLoader = settingsLoader;

            break;
        case "powerProfileToggle":
            if (widget.powerProfile !== undefined)
                widget.powerProfile = powerProfile;

            break;
        case "colorPicker":
            root.colorPickerWidget = widget;
            if (widget.osd !== undefined)
                widget.osd = root.osd;

            break;
        case "mediaPlayer":
            if (widget.mediaPlayer !== undefined)
                widget.mediaPlayer = mediaPlayer;

            break;
        }
    }

    // --- PanelWindow configuration ---
    WlrLayershell.namespace: "matushell:bar"
    color: "transparent"
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: _contentHeight + _bulge + _topPad + _bottomPad
    exclusiveZone: _contentHeight + _topPad + _bottomPad

    // add some mask region so click through works on the curved corners in hugging mode, and the area below the bar in flat mode
    mask: Region {
        // Flat mode mask: flat bar rect with radius
        Region {
            item: root._isFlat ? flatBg : null
            radius: MatusConfig.barFlatRadius
        }

        // Hugging mode mask: main bar rect
        Region {
            item: !root._isFlat ? huggingBg : null
        }

        // Left corner (hugging mode)
        Region {
            x: 0
            y: root._contentHeight
            width: !root._isFlat ? root._bulge : 0
            height: !root._isFlat ? root._bulge : 0

            Region {
                x: 0
                y: root._contentHeight
                width: !root._isFlat ? 2 * root._bulge : 0
                height: !root._isFlat ? 2 * root._bulge : 0
                shape: RegionShape.Ellipse
                intersection: Intersection.Subtract
            }
        }

        // Right corner (hugging mode)
        Region {
            x: root.width - root._bulge
            y: root._contentHeight
            width: !root._isFlat ? root._bulge : 0
            height: !root._isFlat ? root._bulge : 0

            Region {
                x: root.width - 2 * root._bulge
                y: root._contentHeight
                width: !root._isFlat ? 2 * root._bulge : 0
                height: !root._isFlat ? 2 * root._bulge : 0
                shape: RegionShape.Ellipse
                intersection: Intersection.Subtract
            }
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
    Rectangle {
        id: flatBg

        visible: root._isFlat
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: MatusConfig.barFlatTopMargin
        width: root.width * (MatusConfig.barWidth / 100)
        height: root._contentHeight
        radius: MatusConfig.barFlatRadius
        color: root._barColor
    }

    // Hugging mode: full-width flat bar
    Rectangle {
        id: huggingBg

        visible: !root._isFlat
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root._contentHeight
        color: root._barColor
    }

    // Hugging mode: jelly-drop quarter-circle decorators at screen-edge corners
    Item {
        visible: !root._isFlat
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: root._contentHeight
        height: root._bulge

        RoundCorner {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            implicitSize: root._bulge
            color: root._barColor
            corner: RoundCorner.CornerEnum.TopLeft
        }

        RoundCorner {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            implicitSize: root._bulge
            color: root._barColor
            corner: RoundCorner.CornerEnum.TopRight
        }
    }

    // --- Widget content area (placed above the background) ---
    // Single instance, positioned dynamically per mode
    Item {
        id: contentArea

        anchors.top: parent.top
        // needs to add the topPad so flat mode content is pushed down to match the bulge+topPad height of hugging mode
        anchors.topMargin: root._topPad + Math.floor(Theming.barPadding / 2)
        anchors.horizontalCenter: parent.horizontalCenter
        width: root._isFlat ? (root.width * (MatusConfig.barWidth / 100) - 2 * Theming.barPadding) : (root.width - 2 * Theming.barPadding)
        height: Theming.barHeight

        // Left section — widgets anchored to the left edge
        Row {
            id: leftSection

            anchors.left: parent.left
            anchors.leftMargin: Theming.spacingMd
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theming.spacing

            Repeater {
                model: MatusConfig.barLeftLayout

                delegate: Loader {
                    required property string modelData

                    active: root.isWidgetVisible(modelData)
                    y: (leftSection.height - height) / 2
                    source: root.getWidgetUrl(modelData)
                    onLoaded: root.wireWidgetProps(item, modelData)
                }
            }
        }

        // Middle section — widgets centered horizontally
        Row {
            id: middleSection

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theming.spacing

            Repeater {
                model: MatusConfig.barMiddleLayout

                delegate: Loader {
                    required property string modelData

                    active: root.isWidgetVisible(modelData)
                    y: (middleSection.height - height) / 2
                    source: root.getWidgetUrl(modelData)
                    onLoaded: root.wireWidgetProps(item, modelData)
                }
            }
        }

        // Right section — widgets anchored to the right edge
        Row {
            id: rightSection

            anchors.right: parent.right
            anchors.rightMargin: Theming.spacingMd
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theming.spacing

            Repeater {
                model: MatusConfig.barRightLayout

                delegate: Loader {
                    required property string modelData

                    active: root.isWidgetVisible(modelData)
                    y: (rightSection.height - height) / 2
                    source: root.getWidgetUrl(modelData)
                    onLoaded: root.wireWidgetProps(item, modelData)
                }
            }
        }
    }

    // --- Service references (startup + idle) ---
    IdleInhibitor {
        window: root
        // Reference MatusIdleService to ensure it starts at startup
        enabled: MatusIdleService.idleInhibited
    }

    // --- Global shortcuts ---
    GlobalShortcut {
        appid: "matushell"
        name: "settings"
        description: "Toggle settings panel"
        onPressed: settingsLoader.toggle()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "notifications"
        description: "Toggle notification panel"
        onPressed: notificationPanel.toggle()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "controlCenter"
        description: "Toggle control center"
        onPressed: controlCenter.toggle()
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
        onPressed: powerMenuLoader.toggle()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "mediaPlayer"
        description: "Toggle media player"
        onPressed: mediaPlayer.toggle()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "colorPicker"
        description: "Pick a screen color with hyprpicker"
        onPressed: {
            if (root.colorPickerWidget)
                root.colorPickerWidget.pickColor();
        }
    }
}

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Panels.Components

ColumnLayout {
    id: root

    // --- Public API ---
    property var allWidgets: [
        {
            "id": "powerMenuToggle",
            "name": "Power Menu",
            "icon": "power_settings_new"
        },
        {
            "id": "themeToggle",
            "name": "Theme",
            "icon": "light_mode"
        },
        {
            "id": "idleToggle",
            "name": "Idle",
            "icon": "visibility"
        },
        {
            "id": "systemMonitor",
            "name": "System Monitor",
            "icon": "memory"
        },
        {
            "id": "clock",
            "name": "Clock",
            "icon": "schedule"
        },
        {
            "id": "workspaces",
            "name": "Workspaces",
            "icon": "apps"
        },
        {
            "id": "weather",
            "name": "Weather",
            "icon": "cloudy"
        },
        {
            "id": "dateWidget",
            "name": "Date",
            "icon": "calendar_month"
        },
        {
            "id": "powerProfileToggle",
            "name": "Power Profile",
            "icon": "bolt"
        },
        {
            "id": "controlCenterToggle",
            "name": "Control Center",
            "icon": "tune"
        },
        {
            "id": "settingsToggle",
            "name": "Settings",
            "icon": "settings"
        },
        {
            "id": "notificationToggle",
            "name": "Notifications",
            "icon": "notifications"
        },
        {
            "id": "mediaPlayer",
            "name": "Media Player",
            "icon": "music_note"
        },
        {
            "id": "systemTray",
            "name": "System Tray",
            "icon": "grid_view"
        },
        {
            "id": "colorPicker",
            "name": "Color Picker",
            "icon": "colorize"
        },
        {
            "id": "wallpaperToggle",
            "name": "Wallpaper",
            "icon": "wallpaper"
        },
        {
            "id": "osIcon",
            "name": "OS Icon",
            "icon": "dvr"
        },
        {
            "id": "audioVisualizer",
            "name": "Audio Visualizer",
            "icon": "graphic_eq"
        }
    ]

    // --- Internal State ---
    property string expandedSection: ""

    readonly property bool barHeightSliderLast: !barWidthSlider.visible && !barTopMarginSlider.visible && !barBottomMarginSlider.visible && !barFloatRadiusSlider.visible
    readonly property bool barWidthSliderLast: !barTopMarginSlider.visible && !barBottomMarginSlider.visible && !barFloatRadiusSlider.visible

    function availableFor() {
        var used = [].concat(MatusConfig.barLeftLayout, MatusConfig.barMiddleLayout, MatusConfig.barRightLayout);
        return root.allWidgets.filter(function (w) {
            return !used.includes(w.id);
        });
    }

    function resetDropdowns() {
        expandedSection = "";
    }

    function getWidgetName(id) {
        var w = root.allWidgets.find(function (w) {
            return w.id === id;
        });
        return w ? w.name : id;
    }

    function getWidgetIcon(id) {
        var w = root.allWidgets.find(function (w) {
            return w.id === id;
        });
        return w ? w.icon : "";
    }

    function pickOsIcon() {
        MatusYadService.pick({
            "title": "Pick OS icon",
            "preview": true,
            "fileFilter": "Images | *.png *.svg *.svgz *.jpg *.jpeg *.webp"
        }, function (path) {
            MatusConfig.osIconPath = path;
            MatusLogger.log("Set", "OS icon path: " + path);
        });
    }

    width: parent.width
    spacing: Math.round(2 * Theming.spacingMultiplier)

    // --- Section: Bar Geometry ---
    HubSectionHeader {
        first: true
        text: "Bar Geometry"
    }

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        iconName: "crop_square"
        title: "Bar shape"
        active: true
        subtitle: MatusConfig.barMode === "connected" ? "Connected to screen frame" : "Float floating pill"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Float", "Connected"]
                currentIndex: MatusConfig.barMode === "connected" ? 1 : 0
                onSelected: function (index) {
                    const mode = index === 0 ? "float" : "connected";
                    MatusConfig.barMode = mode;
                    MatusLogger.log("Set", "Bar mode: " + mode);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.barMode === "connected"
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Connected style"
        active: true
        subtitle: MatusConfig.barConnectedShape === "waterdrop" ? "Flush with top bezel" : "Merged with frame edges"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Hugging", "Waterdrop"]
                currentIndex: MatusConfig.barConnectedShape === "waterdrop" ? 1 : 0
                onSelected: function (index) {
                    const shape = index === 0 ? "hugging" : "waterdrop";
                    MatusConfig.barConnectedShape = shape;
                    MatusLogger.log("Set", "Bar connected shape: " + shape);
                }
            }
        ]
    }

    MatusConnectedRow {
        first: false
        last: false
        interactive: false
        iconName: "keyboard_capslock"
        title: "Auto-hide bar"
        active: MatusConfig.barAutoHide !== "off"
        subtitle: MatusConfig.barAutoHide === "smart" ? "Hide when windows are on screen" : MatusConfig.barAutoHide === "always" ? "Always hide when not in use" : "Disabled"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Off", "Always", "Smart"]
                currentIndex: MatusConfig.barAutoHide === "smart" ? 2 : MatusConfig.barAutoHide === "always" ? 1 : 0
                onSelected: function (index) {
                    const mode = index === 0 ? "off" : index === 1 ? "always" : "smart";
                    MatusConfig.barAutoHide = mode;
                    MatusLogger.log("Set", "Bar auto-hide: " + mode);
                }
            }
        ]
    }

    MatusSliderRow {
        id: barHeightSlider

        first: false
        last: root.barHeightSliderLast
        connected: true
        width: parent.width
        title: "Bar height"
        subtitle: "Inner height of the status bar"
        iconName: "height"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: MatusConfig.barHeight
        minValue: 20
        maxValue: 50
        unit: " px"
        defaultValue: MatusConfig.defaults.barHeight
        onSliderValueChanged: function (newValue) {
            MatusConfig.barHeight = newValue;
            MatusLogger.log("Set", "Bar height: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.barHeight = MatusConfig.defaults.barHeight;
            barHeightSlider.value = Qt.binding(function () {
                return MatusConfig.barHeight;
            });
            MatusLogger.log("Set", "Bar height reset to " + MatusConfig.defaults.barHeight + "px");
        }
    }

    MatusConnectedStepperRow {
        id: barWidthSlider

        visible: MatusConfig.barMode === "float" || (MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "waterdrop")
        first: false
        last: root.barWidthSliderLast
        title: "Bar width"
        subtitle: "Percentage of screen width"
        iconName: "unfold_less"
        value: MatusConfig.barWidth
        from: 20
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.barWidth = newValue;
            MatusLogger.log("Set", "Bar width: " + newValue + "%");
        }
    }

    MatusConnectedStepperRow {
        id: barTopMarginSlider

        visible: MatusConfig.barMode === "float"
        first: false
        last: false
        title: "Top margin"
        subtitle: "Shift the bar down from the screen edge"
        iconName: "vertical_align_top"
        value: MatusConfig.barFloatTopMargin
        from: 0
        to: 30
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.barFloatTopMargin = newValue;
            MatusLogger.log("Set", "Bar top margin: " + newValue + "px");
        }
    }

    MatusConnectedStepperRow {
        id: barBottomMarginSlider

        visible: MatusConfig.barMode === "float"
        first: false
        last: false
        title: "Bottom margin"
        subtitle: "Gap between the bar and windows below it"
        iconName: "vertical_align_bottom"
        value: MatusConfig.barFloatBottomMargin
        from: 0
        to: 30
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.barFloatBottomMargin = newValue;
            MatusLogger.log("Set", "Bar bottom margin: " + newValue + "px");
        }
    }

    MatusSliderRow {
        id: barFloatRadiusSlider

        visible: MatusConfig.barMode === "float"
        first: false
        last: true
        connected: true
        width: parent.width
        title: "Corner radius"
        subtitle: "Rounding size of the bar corners"
        iconName: "rounded_corner"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: MatusConfig.barFloatRadius
        minValue: 0
        maxValue: 30
        unit: " px"
        defaultValue: MatusConfig.defaults.barFloatRadius
        onSliderValueChanged: function (newValue) {
            MatusConfig.barFloatRadius = newValue;
            MatusLogger.log("Set", "Bar float corner radius: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.barFloatRadius = MatusConfig.defaults.barFloatRadius;
            barFloatRadiusSlider.value = Qt.binding(function () {
                return MatusConfig.barFloatRadius;
            });
            MatusLogger.log("Set", "Bar float corner radius reset to " + MatusConfig.defaults.barFloatRadius + "px");
        }
    }

    // --- Section: Bar Widgets ---
    HubSectionHeader {
        text: "Bar Widgets"
    }

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        iconName: "link"
        title: "Connected overlays"
        active: MatusConfig.connectedOverlay
        subtitle: MatusConfig.connectedOverlay ? "Panels emerge from the bar" : "Panels float below the bar"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Popup", "Connected"]
                currentIndex: MatusConfig.connectedOverlay ? 1 : 0
                onSelected: function (index) {
                    MatusConfig.connectedOverlay = index === 1;
                    MatusLogger.log("Set", "Connected overlay: " + MatusConfig.connectedOverlay);
                }
            }
        ]
    }

    MatusConnectedRow {
        id: osIconRow

        first: false
        last: !iconPathRow.visible && !tintIconRow.visible
        interactive: false
        iconName: "dvr"
        title: "OS icon"
        active: true
        subtitle: MatusConfig.osIconMode === "custom" ? "Custom icon path" : "Auto-detect from distro"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Auto", "Custom"]
                currentIndex: MatusConfig.osIconMode === "custom" ? 1 : 0
                onSelected: function (index) {
                    MatusConfig.osIconMode = index === 1 ? "custom" : "auto";
                    MatusLogger.log("Set", "OS icon mode: " + MatusConfig.osIconMode);
                }
            }
        ]
    }

    MatusConnectedRow {
        id: iconPathRow

        visible: MatusConfig.osIconMode === "custom"
        first: false
        last: !tintIconRow.visible
        interactive: false
        iconName: "image"
        title: "Icon path"
        active: MatusConfig.osIconPath !== MatusConfig.defaults.osIconPath
        subtitle: MatusConfig.osIconPath.length > 0 ? MatusConfig.osIconPath : "Pick an SVG or PNG"

        rightChildren: [
            MatusButton {
                iconName: "folder_open"
                text: "Browse"
                size: MatusButton.Size.S
                customColor: Theming.primary
                customTextColor: Theming.primaryOn
                onClicked: root.pickOsIcon()
            }
        ]
    }

    MatusConnectedToggleRow {
        id: tintIconRow

        visible: MatusConfig.osIconMode === "custom" && MatusConfig.osIconPath !== ""
        first: false
        last: true
        iconName: "format_color_fill"
        title: "Tint icon"
        active: MatusConfig.osIconTint
        subtitle: MatusConfig.osIconTint ? "Colorized with theme primary color" : "Shown in original colors"
        checked: MatusConfig.osIconTint
        onToggled: {
            MatusConfig.osIconTint = !MatusConfig.osIconTint;
            MatusLogger.log("Set", "OS icon tint: " + MatusConfig.osIconTint);
        }
    }

    // --- Section: Widget Layout ---
    HubSectionHeader {
        text: "Widget Layout"
    }

    BarWidgetPicker {
        Layout.fillWidth: true
        sectionTitle: "Left"
        layout: MatusConfig.barLeftLayout
        availableWidgets: root.availableFor()
        getWidgetName: root.getWidgetName
        getWidgetIcon: root.getWidgetIcon
        expandedSection: root.expandedSection
        onToggleRequest: root.expandedSection = root.expandedSection === "Left" ? "" : "Left"
        onUpdate: function (list) {
            MatusConfig.barLeftLayout = list;
        }
    }

    BarWidgetPicker {
        Layout.fillWidth: true
        Layout.topMargin: Theming.spacing
        sectionTitle: "Middle"
        layout: MatusConfig.barMiddleLayout
        availableWidgets: root.availableFor()
        getWidgetName: root.getWidgetName
        getWidgetIcon: root.getWidgetIcon
        expandedSection: root.expandedSection
        onToggleRequest: root.expandedSection = root.expandedSection === "Middle" ? "" : "Middle"
        onUpdate: function (list) {
            MatusConfig.barMiddleLayout = list;
        }
    }

    BarWidgetPicker {
        Layout.fillWidth: true
        Layout.topMargin: Theming.spacing
        sectionTitle: "Right"
        layout: MatusConfig.barRightLayout
        availableWidgets: root.availableFor()
        getWidgetName: root.getWidgetName
        getWidgetIcon: root.getWidgetIcon
        expandedSection: root.expandedSection
        onToggleRequest: root.expandedSection = root.expandedSection === "Right" ? "" : "Right"
        onUpdate: function (list) {
            MatusConfig.barRightLayout = list;
        }
    }
}

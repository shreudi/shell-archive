import QtQuick
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.Hub.Shared
import qs.Modules.Hub.Tabs.Panels.Components

Column {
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
    // Accordion: opening one card collapses any others. Reset when Settings closes.
    property string expandedSection: ""
    property var overlay: null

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

    // Open yad file picker at $HOME for custom OS icon.
    function pickOsIcon() {
        MatusYadService.pick({
            "title": "Pick OS icon",
            "preview": true,
            "fileFilter": "Images | *.png *.svg *.svgz *.jpg *.jpeg *.webp",
            "overlay": root.overlay
        }, function (path) {
            MatusConfig.osIconPath = path;
            MatusLogger.log("Set", "OS icon path: " + path);
        });
    }

    width: parent.width
    spacing: Theming.spacingLg

    // Bar layout settings
    Column {
        width: parent.width
        spacing: Theming.spacing

        // Bar shape mode: Float vs Connected
        MatusSettingsRow {
            iconName: "crop_square"
            title: "Bar shape"
            active: true
            subtitle: MatusConfig.barMode === "connected" ? "Connected to screen frame" : "Float floating pill"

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
        }

        // Connected style: Hugging vs Waterdrop (visible only when Connected)
        MatusSettingsRow {
            iconName: "category"
            title: "Connected style"
            visible: MatusConfig.barMode === "connected"
            active: true
            subtitle: MatusConfig.barConnectedShape === "waterdrop" ? "Flush with top bezel" : "Merged with frame edges"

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
        }

        // Auto-hide mode: Off / Always / Smart
        MatusSettingsRow {
            iconName: "keyboard_capslock"
            title: "Auto-hide bar"
            active: MatusConfig.barAutoHide !== "off"
            subtitle: MatusConfig.barAutoHide === "smart" ? "Hide when windows are on screen" : MatusConfig.barAutoHide === "always" ? "Always hide when not in use" : "Disabled"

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
        }

        // Bar height slider (available in both modes)
        MatusSliderRow {
            id: barHeightSlider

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

        // Float/Waterdrop-mode: bar width percentage
        MatusSliderRow {
            id: barWidthSlider

            width: parent.width
            visible: MatusConfig.barMode === "float" || (MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "waterdrop")
            title: "Bar width"
            subtitle: "Percentage of screen width"
            iconName: "unfold_less"
            sliderVariant: MatusSlider.Variant.XXS
            mode: MatusSliderRow.Mode.Title
            value: MatusConfig.barWidth
            minValue: 20
            maxValue: 100
            unit: "%"
            defaultValue: MatusConfig.defaults.barWidth
            onSliderValueChanged: function (newValue) {
                MatusConfig.barWidth = newValue;
                MatusLogger.log("Set", "Bar width: " + newValue + "%");
            }
            onResetClicked: {
                MatusConfig.barWidth = MatusConfig.defaults.barWidth;
                barWidthSlider.value = Qt.binding(function () {
                    return MatusConfig.barWidth;
                });
                MatusLogger.log("Set", "Bar width reset to " + MatusConfig.defaults.barWidth + "%");
            }
        }

        // Float-mode: top margin from screen edge
        MatusSliderRow {
            id: barTopMarginSlider

            width: parent.width
            visible: MatusConfig.barMode === "float"
            title: "Top margin"
            subtitle: "Shift the bar down from the screen edge"
            iconName: "vertical_align_top"
            sliderVariant: MatusSlider.Variant.XXS
            mode: MatusSliderRow.Mode.Title
            value: MatusConfig.barFlatTopMargin
            minValue: 0
            maxValue: 30
            unit: " px"
            defaultValue: MatusConfig.defaults.barFlatTopMargin
            onSliderValueChanged: function (newValue) {
                MatusConfig.barFlatTopMargin = newValue;
                MatusLogger.log("Set", "Bar top margin: " + newValue + "px");
            }
            onResetClicked: {
                MatusConfig.barFlatTopMargin = MatusConfig.defaults.barFlatTopMargin;
                barTopMarginSlider.value = Qt.binding(function () {
                    return MatusConfig.barFlatTopMargin;
                });
                MatusLogger.log("Set", "Bar top margin reset to " + MatusConfig.defaults.barFlatTopMargin + "px");
            }
        }

        // Float-mode: bottom margin to windows below
        MatusSliderRow {
            id: barBottomMarginSlider

            width: parent.width
            visible: MatusConfig.barMode === "float"
            title: "Bottom margin"
            subtitle: "Gap between the bar and windows below it"
            iconName: "vertical_align_bottom"
            sliderVariant: MatusSlider.Variant.XXS
            mode: MatusSliderRow.Mode.Title
            value: MatusConfig.barFlatBottomMargin
            minValue: 0
            maxValue: 30
            unit: " px"
            defaultValue: MatusConfig.defaults.barFlatBottomMargin
            onSliderValueChanged: function (newValue) {
                MatusConfig.barFlatBottomMargin = newValue;
                MatusLogger.log("Set", "Bar bottom margin: " + newValue + "px");
            }
            onResetClicked: {
                MatusConfig.barFlatBottomMargin = MatusConfig.defaults.barFlatBottomMargin;
                barBottomMarginSlider.value = Qt.binding(function () {
                    return MatusConfig.barFlatBottomMargin;
                });
                MatusLogger.log("Set", "Bar bottom margin reset to " + MatusConfig.defaults.barFlatBottomMargin + "px");
            }
        }

        // Float-mode: rounded corners slider
        MatusSliderRow {
            id: barFlatRadiusSlider

            width: parent.width
            visible: MatusConfig.barMode === "float"
            title: "Corner radius"
            subtitle: "Rounding size of the bar corners"
            iconName: "rounded_corner"
            sliderVariant: MatusSlider.Variant.XXS
            mode: MatusSliderRow.Mode.Title
            value: MatusConfig.barFlatRadius
            minValue: 0
            maxValue: 30
            unit: " px"
            defaultValue: MatusConfig.defaults.barFlatRadius
            onSliderValueChanged: function (newValue) {
                MatusConfig.barFlatRadius = newValue;
                MatusLogger.log("Set", "Bar flat corner radius: " + newValue + "px");
            }
            onResetClicked: {
                MatusConfig.barFlatRadius = MatusConfig.defaults.barFlatRadius;
                barFlatRadiusSlider.value = Qt.binding(function () {
                    return MatusConfig.barFlatRadius;
                });
                MatusLogger.log("Set", "Bar flat corner radius reset to " + MatusConfig.defaults.barFlatRadius + "px");
            }
        }
    }

    MatusDivider {}

    // Bar widget settings
    Column {
        width: parent.width
        spacing: Theming.spacing

        HubSectionHeader {
            text: "Bar Widgets"
        }

        MatusSettingsRow {
            iconName: "link"
            title: "Connected overlays"
            active: MatusConfig.connectedOverlay
            subtitle: MatusConfig.connectedOverlay ? "Panels emerge from the bar" : "Panels float below the bar"

            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Popup", "Connected"]
                currentIndex: MatusConfig.connectedOverlay ? 1 : 0
                onSelected: function (index) {
                    MatusConfig.connectedOverlay = index === 1;
                    MatusLogger.log("Set", "Connected overlay: " + MatusConfig.connectedOverlay);
                }
            }
        }

        MatusSettingsRow {
            iconName: "palette"
            title: "Widget color"
            active: true
            subtitle: MatusConfig.barWidgetColor === "container" ? "Container accent" : "Primary accent"

            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Primary", "Container"]
                currentIndex: MatusConfig.barWidgetColor === "container" ? 1 : 0
                onSelected: function (index) {
                    const mode = index === 0 ? "primary" : "container";
                    MatusConfig.barWidgetColor = mode;
                    MatusLogger.log("Set", "Bar widget color: " + mode);
                }
            }
        }

        // OS icon mode: auto-detect from distro or custom path
        MatusSettingsRow {
            iconName: "dvr"
            title: "OS icon"
            active: true
            subtitle: MatusConfig.osIconMode === "custom" ? "Custom icon path" : "Auto-detect from distro"

            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Auto", "Custom"]
                currentIndex: MatusConfig.osIconMode === "custom" ? 1 : 0
                onSelected: function (index) {
                    MatusConfig.osIconMode = index === 1 ? "custom" : "auto";
                    MatusLogger.log("Set", "OS icon mode: " + MatusConfig.osIconMode);
                }
            }
        }

        // Custom OS icon path (visible only in custom mode) — Browse button
        // opens the yad picker; the full path is shown in the row subtitle.
        MatusSettingsRow {
            iconName: "image"
            title: "Icon path"
            active: MatusConfig.osIconPath !== MatusConfig.defaults.osIconPath
            visible: MatusConfig.osIconMode === "custom"
            subtitle: MatusConfig.osIconPath.length > 0 ? MatusConfig.osIconPath : "Pick an SVG or PNG"

            MatusButton {
                iconName: "folder_open"
                text: "Browse"
                size: MatusButton.Size.S
                customColor: Theming.primary
                customTextColor: Theming.primaryOn
                onClicked: root.pickOsIcon()
            }
        }

        // Tint the custom icon using the theme primary color (same colorization
        // pipeline as auto mode). Off by default — full-color custom icons.
        MatusSettingsRow {
            iconName: "format_color_fill"
            title: "Tint icon"
            active: MatusConfig.osIconTint
            visible: MatusConfig.osIconMode === "custom" && MatusConfig.osIconPath !== ""
            subtitle: MatusConfig.osIconTint ? "Colorized with theme primary color" : "Shown in original colors"

            MatusToggleSwitch {
                checked: MatusConfig.osIconTint
                onToggled: {
                    MatusConfig.osIconTint = !MatusConfig.osIconTint;
                    MatusLogger.log("Set", "OS icon tint: " + MatusConfig.osIconTint);
                }
            }
        }
    }

    MatusDivider {}

    // Bar widget layout
    Column {
        width: parent.width
        spacing: Theming.spacing

        HubSectionHeader {
            text: "Widget Layout"
        }

        // Each BarWidgetPicker card manages the widgets for one bar position
        // Accordion: opening one collapses any others via shared expandedSection
        BarWidgetPicker {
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
}

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Panels.Components

Column {
    id: root

    // --- Public API ---
    property var allWidgets: [
        {
            "id": "activeWindow",
            "name": "Active Window",
            "icon": "desktop_windows"
        },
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
            "id": "clockTools",
            "name": "Clock Tools",
            "icon": "timer"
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
            "id": "notes",
            "name": "Notes",
            "icon": "edit_note"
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
            "id": "audioVisualiser",
            "name": "Audio Visualiser",
            "icon": "graphic_eq",
            "repeatable": true
        },
        {
            "id": "dotSpacer",
            "name": "Dot Spacer",
            "icon": "lens",
            "repeatable": true
        },
        {
            "id": "verticalSpacer",
            "name": "Vertical Spacer",
            "icon": "align_self_stretch",
            "repeatable": true
        }
    ]

    // --- Internal State ---
    property string expandedSection: ""

    // Spacing steppers apply when any section uses the matching style (respects unify)
    readonly property bool usePillSpacing: MatusConfig.bar.unifyGroupStyle ? MatusConfig.bar.groupStyle === "pills" : [MatusConfig.bar.leftGroupStyle, MatusConfig.bar.middleGroupStyle, MatusConfig.bar.rightGroupStyle].includes("pills")
    readonly property bool useNoneSpacing: MatusConfig.bar.unifyGroupStyle ? MatusConfig.bar.groupStyle === "none" : [MatusConfig.bar.leftGroupStyle, MatusConfig.bar.middleGroupStyle, MatusConfig.bar.rightGroupStyle].includes("none")

    // Color roles offered for bar widget-group chrome (Theming.barGroupColor)
    readonly property var groupColorRoles: [
        {
            "text": "Surface",
            "value": "surfaceContainer"
        },
        {
            "text": "Surface low",
            "value": "surfaceContainerLow"
        },
        {
            "text": "Surface high",
            "value": "surfaceContainerHigh"
        },
        {
            "text": "Surface highest",
            "value": "surfaceContainerHighest"
        },
        {
            "text": "Surface variant",
            "value": "surfaceVariant"
        },
        {
            "text": "Primary",
            "value": "primaryContainer"
        },
        {
            "text": "Secondary",
            "value": "secondaryContainer"
        },
        {
            "text": "Tertiary",
            "value": "tertiaryContainer"
        }
    ]

    readonly property bool barHeightStepperLast: !barWidthStepper.visible && !barTopMarginStepper.visible && !barSideMarginStepper.visible && !barBottomMarginStepper.visible && !barFloatRadiusStepper.visible && !barBackgroundShadowToggle.visible && !barShadowStrengthStepper.visible
    readonly property bool barWidthStepperLast: !barTopMarginStepper.visible && !barSideMarginStepper.visible && !barBottomMarginStepper.visible && !barFloatRadiusStepper.visible && !barBackgroundShadowToggle.visible && !barShadowStrengthStepper.visible

    // --- OS icon ---
    readonly property var osIconModes: ["auto", "gemini", "antigravity", "custom"]
    readonly property bool osIconIsPreset: MatusConfig.bar.widgets.osIcon.mode === "gemini" || MatusConfig.bar.widgets.osIcon.mode === "antigravity"

    function availableFor() {
        var used = [].concat(MatusConfig.bar.leftLayout, MatusConfig.bar.middleLayout, MatusConfig.bar.rightLayout);
        return root.allWidgets.filter(function (w) {
            return w.repeatable || !used.includes(w.id);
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

    function groupStyleSubtitle(style) {
        return style === "segmented" ? "Neighbouring widgets fuse, ChromeOS style" : style === "none" ? "No widget backgrounds at all" : "Each widget is its own floating pill";
    }

    function groupStyleIndex(style) {
        return style === "segmented" ? 1 : style === "none" ? 2 : 0;
    }

    function osIconSubtitle() {
        const mode = MatusConfig.bar.widgets.osIcon.mode;
        if (mode === "custom")
            return "Custom icon path";
        if (mode === "gemini")
            return "Bundled Gemini logo";
        if (mode === "antigravity")
            return "Bundled Antigravity logo";
        return "Auto-detect from distro";
    }

    function pickOsIcon() {
        MatusYadService.pick({
            "title": "Pick OS icon",
            "preview": true,
            "fileFilter": "Images | *.png *.svg *.svgz *.jpg *.jpeg *.webp"
        }, function (path) {
            MatusConfig.bar.widgets.osIcon.path = path;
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
        subtitle: MatusConfig.bar.mode === "connected" ? "Connected to screen frame" : MatusConfig.bar.mode === "island" ? "Dynamic morphing island pill" : "Floating pill"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Float", "Connected", "Dynamic Island"]
                currentIndex: MatusConfig.bar.mode === "connected" ? 1 : MatusConfig.bar.mode === "island" ? 2 : 0
                onSelected: function (index) {
                    const mode = index === 0 ? "float" : index === 1 ? "connected" : "island";
                    MatusConfig.bar.mode = mode;
                    MatusLogger.log("Set", "Bar mode: " + mode);
                }
            }
        ]
    }

    MatusConnectedRow {
        first: false
        last: false
        interactive: false
        iconName: "vertical_align_center"
        title: "Bar position"
        active: true
        subtitle: MatusConfig.bar.position === "bottom" ? "Placed at the bottom of the screen (dock moves to top)" : "Placed at the top of the screen (dock at bottom)"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Top", "Bottom"]
                currentIndex: MatusConfig.bar.position === "bottom" ? 1 : 0
                onSelected: function (index) {
                    const pos = index === 1 ? "bottom" : "top";
                    MatusConfig.bar.position = pos;
                    MatusLogger.log("Set", "Bar position: " + pos);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.bar.mode === "island"
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Island style"
        active: true
        subtitle: MatusConfig.bar.islandStyle === "notch" ? "Flush with top screen bezel notch" : "Floating dynamic island pill"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pill", "Notch"]
                currentIndex: MatusConfig.bar.islandStyle === "notch" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 0 ? "pill" : "notch";
                    MatusConfig.bar.islandStyle = style;
                    MatusLogger.log("Set", "Bar island style: " + style);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.bar.mode === "float"
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Float style"
        active: true
        subtitle: MatusConfig.bar.floatStyle === "isolated" ? "Independent island per section" : "Single continuous floating pill"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Free", "Isolated"]
                currentIndex: MatusConfig.bar.floatStyle === "isolated" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 0 ? "free" : "isolated";
                    MatusConfig.bar.floatStyle = style;
                    MatusLogger.log("Set", "Bar float style: " + style);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.bar.mode === "connected"
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Connected style"
        active: true
        subtitle: MatusConfig.bar.connectedShape === "waterdrop" ? "Flush with top bezel" : MatusConfig.bar.connectedShape === "isolated" ? "M3 hug islands flush with the bezel" : "Merged with frame edges"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Hugging", "Waterdrop", "Isolated"]
                currentIndex: MatusConfig.bar.connectedShape === "waterdrop" ? 1 : MatusConfig.bar.connectedShape === "isolated" ? 2 : 0
                onSelected: function (index) {
                    const shape = index === 0 ? "hugging" : index === 1 ? "waterdrop" : "isolated";
                    MatusConfig.bar.connectedShape = shape;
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
        active: MatusConfig.bar.autoHide !== "off"
        subtitle: MatusConfig.bar.autoHide === "smart" ? "Hide when windows are on screen" : MatusConfig.bar.autoHide === "always" ? "Always hide when not in use" : "Disabled"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Off", "Always", "Smart"]
                currentIndex: MatusConfig.bar.autoHide === "smart" ? 2 : MatusConfig.bar.autoHide === "always" ? 1 : 0
                onSelected: function (index) {
                    const mode = index === 0 ? "off" : index === 1 ? "always" : "smart";
                    MatusConfig.bar.autoHide = mode;
                    MatusLogger.log("Set", "Bar auto-hide: " + mode);
                }
            }
        ]
    }

    MatusStepperRow {
        id: barConnectedFrameThicknessStepper

        visible: MatusConfig.bar.mode === "connected"
        first: false
        last: false
        title: "Connected frame thickness"
        subtitle: "Thickness of the frame around the connected bar"
        iconName: "height"
        value: MatusConfig.bar.connectedFrameThickness
        from: 2
        to: 10
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.connectedFrameThickness = newValue;
            MatusLogger.log("Set", "Bar connected frame thickness: " + newValue + "px");
        }
    }

    MatusStepperRow {
        id: barHeightStepper

        first: false
        last: root.barHeightStepperLast
        title: "Bar height"
        subtitle: "Inner height of the status bar"
        iconName: "height"
        value: MatusConfig.bar.height
        from: 20
        to: 50
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.height = newValue;
            MatusLogger.log("Set", "Bar height: " + newValue + "px");
        }
    }

    MatusStepperRow {
        id: barWidthStepper

        visible: (MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle !== "isolated") || (MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "waterdrop")
        first: false
        last: root.barWidthStepperLast
        title: "Bar width"
        subtitle: "Percentage of screen width"
        iconName: "unfold_less"
        value: MatusConfig.bar.width
        from: 20
        to: 100
        stepSize: 2
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.bar.width = newValue;
            MatusLogger.log("Set", "Bar width: " + newValue + "%");
        }
    }

    MatusStepperRow {
        id: barTopMarginStepper

        visible: MatusConfig.bar.mode === "float" || (MatusConfig.bar.mode === "island" && MatusConfig.bar.islandStyle !== "notch")
        first: false
        last: false
        title: "Top margin"
        subtitle: "Shift the bar down from the screen edge"
        iconName: "vertical_align_top"
        value: MatusConfig.bar.floatTopMargin
        from: 0
        to: 30
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.floatTopMargin = newValue;
            MatusLogger.log("Set", "Bar top margin: " + newValue + "px");
        }
    }

    MatusStepperRow {
        id: barSideMarginStepper

        visible: (MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle === "isolated") || MatusConfig.bar.mode === "island"
        first: false
        last: false
        title: "Side margin"
        subtitle: "Gap between isolated islands and screen edges"
        iconName: "swap_horiz"
        value: MatusConfig.bar.floatSideMargin
        from: 0
        to: 100
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.floatSideMargin = newValue;
            MatusLogger.log("Set", "Bar float side margin: " + newValue + "px");
        }
    }

    MatusStepperRow {
        id: barBottomMarginStepper

        visible: MatusConfig.bar.mode === "float" || (MatusConfig.bar.mode === "island" && MatusConfig.bar.islandStyle !== "notch")
        first: false
        last: false
        title: "Bottom margin"
        subtitle: "Gap between the bar and windows below it"
        iconName: "vertical_align_bottom"
        value: MatusConfig.bar.floatBottomMargin
        from: 0
        to: 30
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.floatBottomMargin = newValue;
            MatusLogger.log("Set", "Bar bottom margin: " + newValue + "px");
        }
    }

    MatusStepperRow {
        id: barFloatRadiusStepper

        visible: MatusConfig.bar.mode === "float"
        first: false
        last: !barBackgroundShadowToggle.visible
        title: "Corner radius"
        subtitle: "Rounding size of the bar corners"
        iconName: "rounded_corner"
        value: MatusConfig.bar.floatRadius
        from: 0
        to: 30
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.floatRadius = newValue;
            MatusLogger.log("Set", "Bar float corner radius: " + newValue + "px");
        }
    }

    MatusToggleRow {
        id: barBackgroundShadowToggle

        visible: MatusConfig.bar.mode === "island"
        first: false
        last: !barShadowStrengthStepper.visible
        iconName: "shadow"
        title: "Bar background shadow"
        subtitle: MatusConfig.bar.shadow ? "Soft gradient shadow behind the bar" : "Disabled"
        active: MatusConfig.bar.shadow
        checked: MatusConfig.bar.shadow
        onToggled: {
            MatusConfig.bar.shadow = !MatusConfig.bar.shadow;
            MatusLogger.log("Set", "Bar background shadow: " + (MatusConfig.bar.shadow ? "enabled" : "disabled"));
        }
    }

    MatusStepperRow {
        id: barShadowStrengthStepper

        visible: MatusConfig.bar.mode === "island" && MatusConfig.bar.shadow
        first: false
        last: true
        title: "Shadow strength"
        subtitle: "Opacity percentage of the background gradient"
        iconName: "opacity"
        value: MatusConfig.bar.shadowStrength
        from: 10
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.bar.shadowStrength = newValue;
            MatusLogger.log("Set", "Bar shadow strength: " + newValue + "%");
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
        iconName: "splitscreen"
        title: "Widget popout mode"
        active: !(MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle === "isolated") && !(MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "isolated") && MatusConfig.bar.mode !== "island"
        subtitle: MatusConfig.bar.mode === "island" ? "Floating (Connected Popout Mode is unavailable in Dynamic Island)" : (MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle === "isolated") ? "Floating (Connected Popout Mode is unavailable in floating isolated)" : (MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "isolated") ? "Floating (Connected Popout Mode is unavailable in M3 hug)" : (MatusConfig.appearance.popoutMode === "connected" ? "Popouts emerge from the bar edge" : "Popouts float below the bar")

        rightChildren: [
            MatusConnectedButton {
                enabled: !(MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle === "isolated") && !(MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "isolated") && MatusConfig.bar.mode !== "island"
                mode: MatusConnectedButton.Mode.TextOnly
                model: ((MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle === "isolated") || (MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "isolated") || MatusConfig.bar.mode === "island") ? ["Float"] : ["Float", "Connected"]
                currentIndex: ((MatusConfig.bar.mode === "float" && MatusConfig.bar.floatStyle === "isolated") || (MatusConfig.bar.mode === "connected" && MatusConfig.bar.connectedShape === "isolated") || MatusConfig.bar.mode === "island") ? 0 : (MatusConfig.appearance.popoutMode === "connected" ? 1 : 0)
                onSelected: function (index) {
                    MatusConfig.appearance.popoutMode = index === 1 ? "connected" : "float";
                    MatusLogger.log("Set", "Popout mode: " + MatusConfig.appearance.popoutMode);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.bar.unifyGroupStyle
        first: false
        last: false
        interactive: false
        iconName: "workspaces"
        title: "Widget grouping"
        active: MatusConfig.bar.groupStyle !== "pills"
        subtitle: root.groupStyleSubtitle(MatusConfig.bar.groupStyle)

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pills", "Segmented", "None"]
                currentIndex: root.groupStyleIndex(MatusConfig.bar.groupStyle)
                onSelected: function (index) {
                    MatusConfig.bar.groupStyle = index === 1 ? "segmented" : index === 2 ? "none" : "pills";
                    MatusLogger.log("Set", "Bar group style: " + MatusConfig.bar.groupStyle);
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "auto_awesome_mosaic"
        title: "Unify group style"
        active: MatusConfig.bar.unifyGroupStyle
        subtitle: MatusConfig.bar.unifyGroupStyle ? "All sections share one grouping mode" : "Each bar section has its own grouping mode"
        checked: MatusConfig.bar.unifyGroupStyle
        onToggled: {
            // Seed per-section styles from the master first so toggling off
            // keeps every section at the current look instead of jumping to defaults
            if (MatusConfig.bar.unifyGroupStyle) {
                MatusConfig.bar.leftGroupStyle = MatusConfig.bar.groupStyle;
                MatusConfig.bar.middleGroupStyle = MatusConfig.bar.groupStyle;
                MatusConfig.bar.rightGroupStyle = MatusConfig.bar.groupStyle;
            }
            MatusConfig.bar.unifyGroupStyle = !MatusConfig.bar.unifyGroupStyle;
            MatusLogger.log("Set", "Unify bar group style: " + MatusConfig.bar.unifyGroupStyle);
        }
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupStyle
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_left"
        title: "Left section widget grouping"
        active: MatusConfig.bar.leftGroupStyle !== "pills"
        subtitle: root.groupStyleSubtitle(MatusConfig.bar.leftGroupStyle)

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pills", "Segmented", "None"]
                currentIndex: root.groupStyleIndex(MatusConfig.bar.leftGroupStyle)
                onSelected: function (index) {
                    MatusConfig.bar.leftGroupStyle = index === 1 ? "segmented" : index === 2 ? "none" : "pills";
                    MatusLogger.log("Set", "Left bar group style: " + MatusConfig.bar.leftGroupStyle);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupStyle
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_center"
        title: "Middle section widget grouping"
        active: MatusConfig.bar.middleGroupStyle !== "pills"
        subtitle: root.groupStyleSubtitle(MatusConfig.bar.middleGroupStyle)

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pills", "Segmented", "None"]
                currentIndex: root.groupStyleIndex(MatusConfig.bar.middleGroupStyle)
                onSelected: function (index) {
                    MatusConfig.bar.middleGroupStyle = index === 1 ? "segmented" : index === 2 ? "none" : "pills";
                    MatusLogger.log("Set", "Middle bar group style: " + MatusConfig.bar.middleGroupStyle);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupStyle
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_right"
        title: "Right section widget grouping"
        active: MatusConfig.bar.rightGroupStyle !== "pills"
        subtitle: root.groupStyleSubtitle(MatusConfig.bar.rightGroupStyle)

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Pills", "Segmented", "None"]
                currentIndex: root.groupStyleIndex(MatusConfig.bar.rightGroupStyle)
                onSelected: function (index) {
                    MatusConfig.bar.rightGroupStyle = index === 1 ? "segmented" : index === 2 ? "none" : "pills";
                    MatusLogger.log("Set", "Right bar group style: " + MatusConfig.bar.rightGroupStyle);
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "tune"
        title: "Unify group colors"
        active: MatusConfig.bar.unifyGroupColors
        subtitle: MatusConfig.bar.unifyGroupColors ? "All sections share one group color" : "Each bar section has its own group color"
        checked: MatusConfig.bar.unifyGroupColors
        onToggled: {
            MatusConfig.bar.unifyGroupColors = !MatusConfig.bar.unifyGroupColors;
            MatusLogger.log("Set", "Unify bar group colors: " + MatusConfig.bar.unifyGroupColors);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.bar.unifyGroupColors
        first: false
        last: false
        interactive: false
        iconName: "palette"
        title: "Group color"
        active: MatusConfig.bar.groupColor !== "surfaceContainer"
        subtitle: "Color role behind widget group pills"

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.groupColorRoles
                currentIndex: {
                    const idx = root.groupColorRoles.findIndex(role => role.value === MatusConfig.bar.groupColor);
                    return idx >= 0 ? idx : 0;
                }
                onSelected: function (index) {
                    MatusConfig.bar.groupColor = root.groupColorRoles[index].value;
                    MatusLogger.log("Set", "Bar group color: " + MatusConfig.bar.groupColor);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupColors
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_left"
        title: "Left section group color"
        active: MatusConfig.bar.leftGroupColor !== "surfaceContainer"
        subtitle: "Color role behind left section widget group pills"

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.groupColorRoles
                currentIndex: {
                    const idx = root.groupColorRoles.findIndex(role => role.value === MatusConfig.bar.leftGroupColor);
                    return idx >= 0 ? idx : 0;
                }
                onSelected: function (index) {
                    MatusConfig.bar.leftGroupColor = root.groupColorRoles[index].value;
                    MatusLogger.log("Set", "Left bar group color: " + MatusConfig.bar.leftGroupColor);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupColors
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_center"
        title: "Middle section group color"
        active: MatusConfig.bar.middleGroupColor !== "surfaceContainer"
        subtitle: "Color role behind middle section widget group pills"

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.groupColorRoles
                currentIndex: {
                    const idx = root.groupColorRoles.findIndex(role => role.value === MatusConfig.bar.middleGroupColor);
                    return idx >= 0 ? idx : 0;
                }
                onSelected: function (index) {
                    MatusConfig.bar.middleGroupColor = root.groupColorRoles[index].value;
                    MatusLogger.log("Set", "Middle bar group color: " + MatusConfig.bar.middleGroupColor);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: !MatusConfig.bar.unifyGroupColors
        first: false
        last: false
        interactive: false
        iconName: "align_horizontal_right"
        title: "Right section group color"
        active: MatusConfig.bar.rightGroupColor !== "surfaceContainer"
        subtitle: "Color role behind right section widget group pills"

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.groupColorRoles
                currentIndex: {
                    const idx = root.groupColorRoles.findIndex(role => role.value === MatusConfig.bar.rightGroupColor);
                    return idx >= 0 ? idx : 0;
                }
                onSelected: function (index) {
                    MatusConfig.bar.rightGroupColor = root.groupColorRoles[index].value;
                    MatusLogger.log("Set", "Right bar group color: " + MatusConfig.bar.rightGroupColor);
                }
            }
        ]
    }

    MatusStepperRow {
        id: pillHeightStepper

        first: false
        last: false
        title: "Pill height"
        subtitle: "Inner height of widget pills"
        iconName: "height"
        value: MatusConfig.bar.pillHeight
        from: 20
        to: 45
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.pillHeight = newValue;
            MatusLogger.log("Set", "Bar pill height: " + newValue + "px");
        }
    }

    MatusStepperRow {
        id: iconButtonSizeStepper

        first: false
        last: false
        title: "Icon button size"
        subtitle: "Diameter of standalone bar icon buttons"
        iconName: "circle"
        value: MatusConfig.bar.iconButtonSize
        from: 20
        to: 45
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.iconButtonSize = newValue;
            MatusLogger.log("Set", "Bar icon button size: " + newValue + "px");
        }
    }

    MatusConnectedRow {
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Icon button style"
        active: MatusConfig.bar.iconStyle !== "material"
        subtitle: MatusConfig.bar.iconStyle === "simple" ? "Simple circular icon buttons" : "Expressive Material shape cookies"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Material", "Simple"]
                currentIndex: MatusConfig.bar.iconStyle === "simple" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "simple" : "material";
                    MatusConfig.bar.iconStyle = style;
                    MatusLogger.log("Set", "Bar icon button style: " + style);
                }
            }
        ]
    }

    MatusStepperRow {
        id: groupPillSpacingStepper

        visible: root.usePillSpacing
        first: false
        last: false
        title: "Pill spacing"
        subtitle: "Gap between widget pills"
        iconName: "space_bar"
        value: MatusConfig.bar.groupPillSpacing
        from: 0
        to: 20
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.groupPillSpacing = newValue;
            MatusLogger.log("Set", "Bar pill spacing: " + newValue + "px");
        }
    }

    MatusStepperRow {
        id: groupNoneSpacingStepper

        visible: root.useNoneSpacing
        first: false
        last: false
        title: "Widget spacing"
        subtitle: "Gap between unstyled widgets"
        iconName: "space_bar"
        value: MatusConfig.bar.groupNoneSpacing
        from: 0
        to: 20
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.bar.groupNoneSpacing = newValue;
            MatusLogger.log("Set", "Bar none spacing: " + newValue + "px");
        }
    }

    MatusConnectedRow {
        id: osIconRow

        first: false
        last: MatusConfig.bar.widgets.osIcon.mode === "auto"
        interactive: false
        iconName: "dvr"
        title: "OS icon"
        active: true
        subtitle: root.osIconSubtitle()

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Simple", "Material"]
                currentIndex: MatusConfig.bar.widgets.osIcon.style === "material" ? 1 : 0
                onSelected: function (index) {
                    MatusConfig.bar.widgets.osIcon.style = index === 1 ? "material" : "simple";
                    MatusLogger.log("Set", "OS icon style: " + MatusConfig.bar.widgets.osIcon.style);
                }
            },
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: root.osIconModes
                currentIndex: root.osIconModes.indexOf(MatusConfig.bar.widgets.osIcon.mode)
                onSelected: function (index) {
                    MatusConfig.bar.widgets.osIcon.mode = root.osIconModes[index];
                    MatusLogger.log("Set", "OS icon mode: " + MatusConfig.bar.widgets.osIcon.mode);
                }
            }
        ]
    }

    MatusConnectedRow {
        id: iconPathRow

        visible: MatusConfig.bar.widgets.osIcon.mode === "custom"
        first: false
        last: MatusConfig.bar.widgets.osIcon.path === ""
        interactive: false
        iconName: "image"
        title: "Icon path"
        active: MatusConfig.bar.widgets.osIcon.path !== ""
        subtitle: MatusConfig.bar.widgets.osIcon.path.length > 0 ? MatusConfig.bar.widgets.osIcon.path : "Pick an SVG or PNG"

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

    MatusToggleRow {
        id: tintIconRow

        visible: root.osIconIsPreset || (MatusConfig.bar.widgets.osIcon.mode === "custom" && MatusConfig.bar.widgets.osIcon.path !== "")
        first: false
        last: true
        iconName: "format_color_fill"
        title: "Tint icon"
        active: MatusConfig.bar.widgets.osIcon.tint
        subtitle: MatusConfig.bar.widgets.osIcon.tint ? "Colorized with theme primary color" : "Shown in original colors"
        checked: MatusConfig.bar.widgets.osIcon.tint
        onToggled: {
            MatusConfig.bar.widgets.osIcon.tint = !MatusConfig.bar.widgets.osIcon.tint;
            MatusLogger.log("Set", "OS icon tint: " + MatusConfig.bar.widgets.osIcon.tint);
        }
    }

    // --- Section: Widget Layout ---
    HubSectionHeader {
        text: "Widget Layout"
    }

    BarWidgetPicker {
        first: true
        last: false
        width: parent.width
        sectionTitle: "Left Section"
        layout: MatusConfig.bar.leftLayout
        availableWidgets: root.availableFor()
        getWidgetName: root.getWidgetName
        getWidgetIcon: root.getWidgetIcon
        expandedSection: root.expandedSection
        onToggleRequest: root.expandedSection = root.expandedSection === "Left Section" ? "" : "Left Section"
        onUpdate: function (list) {
            MatusConfig.bar.leftLayout = list;
        }
    }

    BarWidgetPicker {
        first: false
        last: false
        width: parent.width
        sectionTitle: "Middle Section"
        layout: MatusConfig.bar.middleLayout
        availableWidgets: root.availableFor()
        getWidgetName: root.getWidgetName
        getWidgetIcon: root.getWidgetIcon
        expandedSection: root.expandedSection
        onToggleRequest: root.expandedSection = root.expandedSection === "Middle Section" ? "" : "Middle Section"
        onUpdate: function (list) {
            MatusConfig.bar.middleLayout = list;
        }
    }

    BarWidgetPicker {
        first: false
        last: true
        width: parent.width
        sectionTitle: "Right Section"
        layout: MatusConfig.bar.rightLayout
        availableWidgets: root.availableFor()
        getWidgetName: root.getWidgetName
        getWidgetIcon: root.getWidgetIcon
        expandedSection: root.expandedSection
        onToggleRequest: root.expandedSection = root.expandedSection === "Right Section" ? "" : "Right Section"
        onUpdate: function (list) {
            MatusConfig.bar.rightLayout = list;
        }
    }
}

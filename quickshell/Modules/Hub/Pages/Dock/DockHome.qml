pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Functions ---
    // Effect presets per icon style; switching styles (re)seeds the four
    // Hub-adjustable values so each style keeps its characteristic look.
    function iconStylePresets(style) {
        if (style === 2)
            return {
                "tint": 90,
                "saturation": -100,
                "contrast": 25,
                "brightness": -25
            };
        return {
            "tint": 90,
            "saturation": 0,
            "contrast": 0,
            "brightness": 25
        };
    }

    function applyIconStylePresets(style) {
        const preset = iconStylePresets(style);
        MatusConfig.dock.iconTint = preset.tint;
        MatusConfig.dock.iconSaturation = preset.saturation;
        MatusConfig.dock.iconContrast = preset.contrast;
        MatusConfig.dock.iconBrightness = preset.brightness;
    }

    title: "Dock & Launcher"
    titleIconName: "bottom_drawer"

    HubSectionHeader {
        first: true
        text: "Dock Settings"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.dock.enabled
        iconName: "bottom_drawer"
        title: "Enable dock"
        subtitle: "Show applications dock at the bottom of the screen"
        active: MatusConfig.dock.enabled
        checked: MatusConfig.dock.enabled
        onToggled: {
            MatusConfig.dock.enabled = !MatusConfig.dock.enabled;
            MatusLogger.log("Set", "Dock enabled: " + MatusConfig.dock.enabled);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.dock.enabled
        first: false
        last: true
        iconName: "push_pin"
        title: "Pin dock"
        subtitle: "Keep the dock always visible instead of auto-hiding"
        active: MatusConfig.dock.pinned
        checked: MatusConfig.dock.pinned
        onToggled: {
            MatusConfig.dock.pinned = !MatusConfig.dock.pinned;
            MatusLogger.log("Set", "Dock pinned: " + MatusConfig.dock.pinned);
        }
    }

    HubSectionHeader {
        visible: MatusConfig.dock.enabled
        first: false
        text: "Dock Style"
    }

    MatusConnectedRow {
        visible: MatusConfig.dock.enabled
        first: true
        last: false
        interactive: false
        iconName: "widgets"
        title: "Dock Style"
        active: true
        subtitle: MatusConfig.dock.style === "material" ? "Icons sit inside Material shapes, monochrome-tinted" : "Plain icons with hover highlight and running dots"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Simple", "Material"]
                currentIndex: MatusConfig.dock.style === "material" ? 1 : 0
                onSelected: function (index) {
                    MatusConfig.dock.style = index === 1 ? "material" : "simple";
                    MatusLogger.log("Set", "Dock style: " + MatusConfig.dock.style);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.dock.enabled
        first: false
        last: false
        interactive: false
        iconName: "waves"
        title: "Dock Mode"
        active: true
        subtitle: MatusConfig.dock.mode === "float" ? "Float above the screen edge with rounded corners" : "Merge into the bottom screen edge"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Connected", "Float"]
                currentIndex: MatusConfig.dock.mode === "float" ? 1 : 0
                onSelected: function (index) {
                    MatusConfig.dock.mode = index === 1 ? "float" : "connected";
                    MatusLogger.log("Set", "Dock mode: " + MatusConfig.dock.mode);
                }
            }
        ]
    }

    MatusStepperRow {
        visible: MatusConfig.dock.enabled && MatusConfig.dock.mode === "float"
        first: false
        last: false
        title: "Edge margin"
        subtitle: "Gap between the dock and the screen edge"
        iconName: "swap_vert"
        value: MatusConfig.dock.floatEdgeMargin
        from: 0
        to: 30
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.dock.floatEdgeMargin = newValue;
            MatusLogger.log("Set", "Dock edge margin: " + newValue + "px");
        }
    }

    MatusStepperRow {
        visible: MatusConfig.dock.enabled && MatusConfig.dock.mode === "float"
        first: false
        last: false
        title: "Corner radius"
        subtitle: "Rounding size of the dock corners"
        iconName: "rounded_corner"
        value: MatusConfig.dock.floatRadius
        from: 0
        to: 30
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.dock.floatRadius = newValue;
            MatusLogger.log("Set", "Dock float corner radius: " + newValue + "px");
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.dock.enabled && MatusConfig.dock.style === "simple"
        first: false
        last: false
        interactive: false
        iconName: "palette"
        title: "Dock Icon Style"
        active: true
        subtitle: {
            if (MatusConfig.dock.iconStyle === 0)
                return "Show all dock icons with their original colors";

            if (MatusConfig.dock.iconStyle === 1)
                return "Tint dock icons with the primary theme color";

            return "Render dock icons in high-contrast monochrome tint";
        }

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Normal", "Tint", "Mono"]
                currentIndex: MatusConfig.dock.iconStyle
                onSelected: function (index) {
                    MatusConfig.dock.iconStyle = index;
                    if (index !== 0)
                        applyIconStylePresets(index);
                    MatusLogger.log("Set", "Dock icon style: " + index);
                }
            }
        ]
    }

    MatusSliderRow {
        visible: MatusConfig.dock.enabled && MatusConfig.dock.style === "simple" && MatusConfig.dock.iconStyle !== 0
        first: false
        last: false
        iconName: "format_color_fill"
        title: "Tint strength"
        subtitle: "How strongly icons take the theme color"
        value: MatusConfig.dock.iconTint
        minValue: 0
        maxValue: 100
        unit: "%"
        defaultValue: iconStylePresets(MatusConfig.dock.iconStyle).tint
        onSliderValueChanged: function (newValue) {
            MatusConfig.dock.iconTint = newValue;
            MatusLogger.log("Set", "Dock icon tint: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.dock.iconTint = iconStylePresets(MatusConfig.dock.iconStyle).tint;
            MatusLogger.log("Set", "Dock icon tint reset");
        }
    }

    MatusSliderRow {
        visible: MatusConfig.dock.enabled && MatusConfig.dock.style === "simple" && MatusConfig.dock.iconStyle !== 0
        first: false
        last: false
        iconName: "water_drop"
        title: "Saturation"
        subtitle: "Color intensity — negative desaturates"
        value: MatusConfig.dock.iconSaturation
        minValue: -100
        maxValue: 100
        unit: "%"
        defaultValue: iconStylePresets(MatusConfig.dock.iconStyle).saturation
        onSliderValueChanged: function (newValue) {
            MatusConfig.dock.iconSaturation = newValue;
            MatusLogger.log("Set", "Dock icon saturation: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.dock.iconSaturation = iconStylePresets(MatusConfig.dock.iconStyle).saturation;
            MatusLogger.log("Set", "Dock icon saturation reset");
        }
    }

    MatusSliderRow {
        visible: MatusConfig.dock.enabled && MatusConfig.dock.style === "simple" && MatusConfig.dock.iconStyle !== 0
        first: false
        last: false
        iconName: "contrast"
        title: "Contrast"
        subtitle: "Difference between light and dark areas"
        value: MatusConfig.dock.iconContrast
        minValue: -100
        maxValue: 100
        unit: "%"
        defaultValue: iconStylePresets(MatusConfig.dock.iconStyle).contrast
        onSliderValueChanged: function (newValue) {
            MatusConfig.dock.iconContrast = newValue;
            MatusLogger.log("Set", "Dock icon contrast: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.dock.iconContrast = iconStylePresets(MatusConfig.dock.iconStyle).contrast;
            MatusLogger.log("Set", "Dock icon contrast reset");
        }
    }

    MatusSliderRow {
        visible: MatusConfig.dock.enabled && MatusConfig.dock.style === "simple" && MatusConfig.dock.iconStyle !== 0
        first: false
        last: false
        iconName: "brightness_6"
        title: "Brightness"
        subtitle: "Lightness of the tinted icons"
        value: MatusConfig.dock.iconBrightness
        minValue: -100
        maxValue: 100
        unit: "%"
        defaultValue: iconStylePresets(MatusConfig.dock.iconStyle).brightness
        onSliderValueChanged: function (newValue) {
            MatusConfig.dock.iconBrightness = newValue;
            MatusLogger.log("Set", "Dock icon brightness: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.dock.iconBrightness = iconStylePresets(MatusConfig.dock.iconStyle).brightness;
            MatusLogger.log("Set", "Dock icon brightness reset");
        }
    }

    MatusStepperRow {
        visible: MatusConfig.dock.enabled
        first: false
        last: false
        title: "Icon size"
        subtitle: "Size of the application icons"
        iconName: "photo_size_select_large"
        value: MatusConfig.dock.iconSize
        from: 20
        to: 60
        stepSize: 1
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.dock.iconSize = newValue;
            MatusLogger.log("Set", "Dock icon size: " + newValue + "px");
        }
    }

    MatusStepperRow {
        visible: MatusConfig.dock.enabled
        first: false
        last: true
        title: "Icon spacing"
        subtitle: "Gap between dock icons"
        iconName: "format_letter_spacing"
        value: MatusConfig.dock.iconSpacing
        from: 0
        to: 24
        stepSize: 2
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.dock.iconSpacing = newValue;
            MatusLogger.log("Set", "Dock icon spacing: " + newValue + "px");
        }
    }

    HubSectionHeader {
        visible: MatusConfig.dock.enabled
        first: false
        text: "Dock Features"
    }

    MatusToggleRow {
        visible: MatusConfig.dock.enabled
        first: true
        last: false
        iconName: "visibility"
        title: "Window previews"
        subtitle: "Hover a dock icon to peek at its open windows"
        active: MatusConfig.dock.previewEnabled
        checked: MatusConfig.dock.previewEnabled
        onToggled: {
            MatusConfig.dock.previewEnabled = !MatusConfig.dock.previewEnabled;
            MatusLogger.log("Set", "Dock previews: " + MatusConfig.dock.previewEnabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.dock.enabled && MatusConfig.dock.previewEnabled
        first: false
        last: false
        interactive: false
        iconName: "picture_in_picture"
        title: "Preview Style"
        active: true
        subtitle: MatusConfig.dock.previewMode === "float" ? "Detached rounded card above the dock" : "Card merges into the dock top edge"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Connected", "Float"]
                currentIndex: MatusConfig.dock.previewMode === "float" ? 1 : 0
                onSelected: function (index) {
                    MatusConfig.dock.previewMode = index === 1 ? "float" : "connected";
                    MatusLogger.log("Set", "Dock preview mode: " + MatusConfig.dock.previewMode);
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.dock.enabled
        first: false
        last: false
        iconName: "keep"
        title: "Show pin button"
        subtitle: "Show a quick pin toggle at the start of the dock"
        active: MatusConfig.dock.showPinButton
        checked: MatusConfig.dock.showPinButton
        onToggled: {
            MatusConfig.dock.showPinButton = !MatusConfig.dock.showPinButton;
            MatusLogger.log("Set", "Dock pin button: " + MatusConfig.dock.showPinButton);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.dock.enabled
        first: false
        last: false
        iconName: "apps"
        title: "Show launcher button"
        subtitle: "Show a button that opens the app launcher at the end of the dock"
        active: MatusConfig.dock.showLauncherButton
        checked: MatusConfig.dock.showLauncherButton
        onToggled: {
            MatusConfig.dock.showLauncherButton = !MatusConfig.dock.showLauncherButton;
            MatusLogger.log("Set", "Dock launcher button: " + MatusConfig.dock.showLauncherButton);
        }
    }

    MatusTextInputRow {
        id: pinnedAppsRow

        visible: MatusConfig.dock.enabled
        first: false
        last: true
        width: parent.width
        iconName: "apps"
        title: "Pinned applications"
        subtitle: "Comma-separated list of application desktop IDs"
        active: true
        inputWidth: 300
        placeholderText: "Applications"
        inputText: MatusConfig.dock.pinnedApps.join(", ")
        isModified: JSON.stringify(MatusConfig.dock.pinnedApps) !== JSON.stringify(["firefox", "kitty", "thunar"])
        onTextSubmitted: function (text) {
            let list = text.split(",").map(item => {
                return item.trim();
            }).filter(item => {
                return item.length > 0;
            });
            MatusConfig.dock.pinnedApps = list;
            MatusLogger.log("Set", "Dock pinned apps: " + JSON.stringify(list));
        }
        onResetClicked: {
            MatusConfig.dock.pinnedApps = ["firefox", "kitty", "thunar"];
            MatusLogger.log("Set", "Dock pinned apps reset to defaults");
        }
    }
}

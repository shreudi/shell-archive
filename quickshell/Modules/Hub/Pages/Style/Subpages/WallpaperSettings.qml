pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Wallpaper Settings"
    isSubPage: true

    // Wallpaper Section
    HubSectionHeader {
        first: true
        text: "Wallpaper"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "wallpaper"
        title: "Wallpaper manager"
        subtitle: !enabled ? "Unavailable while Game Mode disables wallpaper" : "Manage wallpapers from Matushell"
        enabled: !MatusGamemodeService.isLocked("wallpaper")
        active: MatusConfig.wallpaper.enabled
        checked: MatusConfig.wallpaper.enabled
        onToggled: {
            MatusConfig.wallpaper.enabled = !MatusConfig.wallpaper.enabled;
            MatusLogger.log("Set", "Wallpaper manager: " + MatusConfig.wallpaper.enabled);
        }
    }

    MatusToggleRow {
        enabled: MatusConfig.wallpaper.enabled
        active: MatusConfig.wallpaper.enabled
        checked: MatusConfig.wallpaper.parallaxEnabled
        first: false
        last: false
        iconName: "transition_slide"
        title: "Wallpaper parallax"
        subtitle: "Shift the wallpaper on workspace and panel changes"
        onToggled: {
            MatusConfig.wallpaper.parallaxEnabled = !MatusConfig.wallpaper.parallaxEnabled;
            MatusLogger.log("Set", "Wallpaper parallax: " + MatusConfig.wallpaper.parallaxEnabled);
        }
    }

    MatusToggleRow {
        enabled: MatusConfig.wallpaper.enabled
        visible: MatusConfig.wallpaper.parallaxEnabled
        active: MatusConfig.wallpaper.enabled
        checked: MatusConfig.wallpaper.parallaxPanel
        first: false
        last: false
        iconName: "web_asset"
        title: "Panel parallax"
        subtitle: "Shift the wallpaper toward open panels and the expanded island"
        onToggled: {
            MatusConfig.wallpaper.parallaxPanel = !MatusConfig.wallpaper.parallaxPanel;
            MatusLogger.log("Set", "Wallpaper panel parallax: " + MatusConfig.wallpaper.parallaxPanel);
        }
    }

    MatusToggleRow {
        enabled: MatusConfig.wallpaper.enabled
        visible: MatusConfig.wallpaper.parallaxEnabled
        active: MatusConfig.wallpaper.enabled
        checked: MatusConfig.wallpaper.launcherZoom
        first: false
        last: false
        iconName: "zoom_in_map"
        title: "Launcher zoom"
        subtitle: "Zoom the wallpaper further in when the launcher opens"
        onToggled: {
            MatusConfig.wallpaper.launcherZoom = !MatusConfig.wallpaper.launcherZoom;
            MatusLogger.log("Set", "Wallpaper launcher zoom: " + MatusConfig.wallpaper.launcherZoom);
        }
    }

    MatusSliderRow {
        enabled: MatusConfig.wallpaper.enabled
        visible: MatusConfig.wallpaper.parallaxEnabled && MatusConfig.wallpaper.launcherZoom
        first: false
        last: false
        connected: true
        width: parent.width
        iconName: "zoom_in_map"
        title: "Launcher zoom amount"
        subtitle: "How far the wallpaper zooms in for the launcher"
        sliderVariant: MatusSlider.Variant.XXS
        value: Math.round((MatusConfig.wallpaper.launcherZoomAmount - 1.0) * 100)
        minValue: 1
        maxValue: 10
        unit: "%"
        defaultValue: 5

        onSliderValueChanged: newValue => {
            let calculatedZoom = 1.0 + (newValue / 100.0);
            if (Math.abs(MatusConfig.wallpaper.launcherZoomAmount - calculatedZoom) > 0.001) {
                MatusConfig.wallpaper.launcherZoomAmount = calculatedZoom;
                MatusLogger.log("Set", "Wallpaper launcher zoom amount: " + newValue + "%");
            }
        }

        onResetClicked: () => {
            MatusConfig.wallpaper.launcherZoomAmount = 1.05;
            MatusLogger.log("Set", "Wallpaper launcher zoom amount reset to 5%");
        }
    }

    MatusSliderRow {
        enabled: MatusConfig.wallpaper.enabled
        visible: MatusConfig.wallpaper.parallaxEnabled
        first: false
        last: false
        connected: true
        width: parent.width
        iconName: "zoom_in"
        title: "Parallax zoom"
        subtitle: "Overall wallpaper overscan and zoom depth"
        sliderVariant: MatusSlider.Variant.XXS
        value: Math.round((MatusConfig.wallpaper.parallaxZoom - 1.0) * 100)
        minValue: 0
        maxValue: 10
        unit: "%"
        defaultValue: 7

        onSliderValueChanged: newValue => {
            let calculatedZoom = 1.0 + (newValue / 100.0);
            if (Math.abs(MatusConfig.wallpaper.parallaxZoom - calculatedZoom) > 0.001) {
                MatusConfig.wallpaper.parallaxZoom = calculatedZoom;
                MatusLogger.log("Set", "Wallpaper parallax zoom: " + newValue + "%");
            }
        }

        onResetClicked: () => {
            MatusConfig.wallpaper.parallaxZoom = 1.07;
            MatusLogger.log("Set", "Wallpaper parallax zoom reset to 7%");
        }
    }

    MatusConnectedRow {
        enabled: MatusConfig.wallpaper.enabled
        active: MatusConfig.wallpaper.enabled
        first: false
        last: false
        interactive: false
        iconName: "animation"
        title: "Transition (Only works for wallpaper hub picker)"
        subtitle: {
            switch (MatusConfig.wallpaper.transition) {
            case "fade":
                return "Cross-fade";
            case "zoomIn":
                return "Zoom in";
            case "zoomOut":
                return "Zoom out";
            default:
                return "Random mix of all effects";
            }
        }

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: [
                    {
                        text: "Random",
                        value: "random"
                    },
                    {
                        text: "Fade",
                        value: "fade"
                    },
                    {
                        text: "Zoom in",
                        value: "zoomIn"
                    },
                    {
                        text: "Zoom out",
                        value: "zoomOut"
                    }
                ]
                currentIndex: ["random", "fade", "zoomIn", "zoomOut"].indexOf(MatusConfig.wallpaper.transition)
                onSelected: function (index) {
                    MatusConfig.wallpaper.transition = model[index].value;
                    MatusLogger.log("Set", "Wallpaper transition: " + model[index].value);
                }
            }
        ]
    }

    // Animated video quality: oversized sources play a cached proxy
    // (same look on screen, a quarter of the pixels to decode and upload).
    MatusConnectedRow {
        enabled: MatusConfig.wallpaper.enabled
        active: MatusConfig.wallpaper.enabled
        first: false
        last: true
        interactive: false
        iconName: "movie"
        title: "Animated wallpaper quality"
        subtitle: {
            switch (MatusConfig.wallpaper.animatedMode) {
            case "performance":
                return "720p proxy + battery pause";
            case "quality":
                return "Original file, full cost";
            case "static":
                return "Still frame only";
            default:
                return "1080p proxy when needed";
            }
        }

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: [
                    {
                        text: "Auto",
                        value: "auto"
                    },
                    {
                        text: "Performance",
                        value: "performance"
                    },
                    {
                        text: "Quality",
                        value: "quality"
                    },
                    {
                        text: "Static",
                        value: "static"
                    }
                ]
                currentIndex: Math.max(0, ["auto", "performance", "quality", "static"].indexOf(MatusConfig.wallpaper.animatedMode))
                onSelected: function (index) {
                    MatusConfig.wallpaper.animatedMode = model[index].value;
                    MatusLogger.log("Set", "Wallpaper animated mode: " + model[index].value);
                }
            }
        ]
    }
}

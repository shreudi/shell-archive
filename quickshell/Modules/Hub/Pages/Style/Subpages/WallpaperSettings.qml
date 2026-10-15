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

    MatusConnectedRow {
        id: transitionRow

        // transitions for wallpaper handled in qml
        readonly property var qmlModes: [
            {
                text: "Random",
                value: "random",
                desc: "Random mix of all effects"
            },
            {
                text: "Fade",
                value: "fade",
                desc: "Cross-fade"
            },
            {
                text: "Zoom in",
                value: "zoomIn",
                desc: "Zoom in"
            },
            {
                text: "Zoom out",
                value: "zoomOut",
                desc: "Zoom out"
            }
        ]
        // transitions from skwd
        readonly property var skwdModes: [
            {
                text: "Random",
                value: "random",
                desc: "Random skwd effect per apply"
            },
            {
                text: "Fade",
                value: "fade",
                desc: "Plain dissolve"
            },
            {
                text: "Iris",
                value: "iris",
                desc: "Circular reveal"
            },
            {
                text: "Crossfade",
                value: "crossfade",
                desc: "Shader cross-fade"
            },
            {
                text: "Zoom blur",
                value: "zoom-blur-pull",
                desc: "Zoom blur pull"
            },
            {
                text: "Pixelate",
                value: "pixelate",
                desc: "Pixel dissolve"
            },
            {
                text: "Glitch",
                value: "glitch",
                desc: "Digital glitch"
            },
            {
                text: "Morph",
                value: "morph",
                desc: "Warp morph"
            },
            {
                text: "Wipe",
                value: "directional-wipe",
                desc: "Directional wipe"
            },
            {
                text: "Ink",
                value: "ink-splash",
                desc: "Ink splash"
            },
            {
                text: "Smoke",
                value: "smoke",
                desc: "Smoke drift"
            },
            {
                text: "Sand galaxy",
                value: "sand-galaxy",
                desc: "Sand particle galaxy"
            }
        ]
        readonly property bool skwdActive: MatusWallpaperService.delegated(MatusConfig.wallpaper.path)
        readonly property var activeModes: skwdActive ? skwdModes : qmlModes
        readonly property int activeIndex: {
            const value = skwdActive ? MatusConfig.wallpaper.skwdTransition : MatusConfig.wallpaper.transition;
            const idx = activeModes.findIndex(mode => mode.value === value);
            return idx >= 0 ? idx : 0;
        }

        enabled: MatusConfig.wallpaper.enabled
        active: MatusConfig.wallpaper.enabled
        first: false
        last: false
        interactive: false
        iconName: "animation"
        title: "Transition (Only works for wallpaper hub picker)"
        subtitle: activeModes[activeIndex].desc

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: transitionRow.activeModes
                currentIndex: transitionRow.activeIndex
                onSelected: function (index) {
                    if (transitionRow.skwdActive) {
                        MatusConfig.wallpaper.skwdTransition = model[index].value;
                        MatusLogger.log("Set", "skwd wallpaper transition: " + model[index].value);
                    } else {
                        MatusConfig.wallpaper.transition = model[index].value;
                        MatusLogger.log("Set", "Wallpaper transition: " + model[index].value);
                    }
                }
            }
        ]
    }

    MatusToggleRow {
        enabled: MatusConfig.wallpaper.enabled
        active: MatusConfig.wallpaper.enabled
        checked: MatusConfig.wallpaper.parallaxEnabled
        first: false
        last: !MatusConfig.wallpaper.parallaxEnabled
        iconName: "transition_slide"
        title: "Wallpaper parallax (Static images only)"
        subtitle: "Shift on workspace and panel changes (video wallpapers disabled while active)"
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
}

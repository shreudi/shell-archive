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

    // --- Local State ---
    property string validationError: ""
    readonly property var qmlApplyTransitionModes: [
        {
            text: "None",
            value: "none",
            desc: "Instant switch without animation"
        },
        {
            text: "Fade",
            value: "fade",
            desc: "Smooth cross-fade"
        },
        {
            text: "Zoom in",
            value: "zoomIn",
            desc: "Scale up into view"
        },
        {
            text: "Zoom out",
            value: "zoomOut",
            desc: "Scale down into view"
        },
        {
            text: "Random",
            value: "random",
            desc: "Random mix of all transition effects"
        }
    ]
    readonly property var qmlPreviewTransitionModes: [
        {
            text: "None",
            value: "none",
            desc: "Instant switch without animation"
        },
        {
            text: "Fade",
            value: "fade",
            desc: "Smooth cross-fade"
        },
        {
            text: "Zoom in",
            value: "zoomIn",
            desc: "Scale up into view"
        },
        {
            text: "Zoom out",
            value: "zoomOut",
            desc: "Scale down into view"
        },
        {
            text: "Slide",
            value: "slide",
            desc: "Slide matching carousel scroll direction"
        },
        {
            text: "Random",
            value: "random",
            desc: "Random mix of all transition effects"
        }
    ]

    // --- Helpers ---
    function validateAndResolveWorkshopPath(rawPath) {
        if (!rawPath || rawPath.trim().length === 0)
            return "";
        var p = rawPath.trim();
        if (p.indexOf("file://") === 0)
            p = p.substring(7);
        p = p.replace(/\/+$/, "");

        var subpath = "steamapps/workshop/content/431960";
        var idx = p.indexOf(subpath);
        if (idx !== -1)
            return p.substring(0, idx + subpath.length);

        if (p.endsWith("steamapps/workshop/content"))
            return p + "/431960";
        if (p.endsWith("steamapps/workshop"))
            return p + "/content/431960";
        if (p.endsWith("steamapps"))
            return p + "/workshop/content/431960";

        return "";
    }

    function pickWorkshopDir() {
        MatusLogger.log("Set", "Opening Wallpaper Engine workshop directory picker");
        MatusYadService.pick({
            "title": "Select Wallpaper Engine Workshop Directory",
            "directory": true,
            "startDir": MatusConfig.wallpaper.weWorkshopDir || MatusWallpaperService.weWorkshopDir || ""
        }, function (path) {
            if (!path || path.length === 0)
                return;

            var resolved = validateAndResolveWorkshopPath(path);
            if (!resolved) {
                root.validationError = "Invalid path: must contain steamapps/workshop/content/431960";
                MatusLogger.warn("Set", "Rejected invalid Wallpaper Engine path: " + path);
                MatusNotificationService.sendNotification("warning", "Invalid Workshop Directory", "Directory must contain steamapps/workshop/content/431960", false, "Wallpaper Engine", 4000);
                return;
            }

            root.validationError = "";
            MatusConfig.wallpaper.weWorkshopDir = resolved;
            MatusLogger.log("Set", "Wallpaper Engine workshop path set: " + resolved);
            MatusWallpaperService.refreshWallpaperEngine(resolved);
        });
    }

    function resetWorkshopDir() {
        root.validationError = "";
        MatusConfig.wallpaper.weWorkshopDir = "";
        MatusLogger.log("Set", "Wallpaper Engine workshop path reset to default");
        MatusWallpaperService.refreshWallpaperEngine("");
    }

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
        readonly property var qmlModes: root.qmlApplyTransitionModes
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
        title: "Apply transition"
        subtitle: activeModes[activeIndex].desc + " (Hub picker apply)"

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

    MatusConnectedRow {
        id: previewTransitionRow

        readonly property var modes: root.qmlPreviewTransitionModes
        readonly property int activeIndex: {
            const value = MatusConfig.wallpaper.previewTransition;
            const idx = modes.findIndex(mode => mode.value === value);
            return idx >= 0 ? idx : 1;
        }

        enabled: MatusConfig.wallpaper.enabled
        active: MatusConfig.wallpaper.enabled
        first: false
        last: false
        interactive: false
        iconName: "motion_blur"
        title: "Preview transition"
        subtitle: modes[activeIndex].desc

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: previewTransitionRow.modes
                currentIndex: previewTransitionRow.activeIndex
                onSelected: function (index) {
                    MatusConfig.wallpaper.previewTransition = model[index].value;
                    MatusLogger.log("Set", "Wallpaper preview transition: " + model[index].value);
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
        last: true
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

    // Live Wallpaper Section
    HubSectionHeader {
        text: "Live Wallpaper"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "desktop_windows"
        title: "Pause on window appear"
        subtitle: "Pause playback when windows are visible on the workspace"
        enabled: MatusConfig.wallpaper.enabled && !MatusGamemodeService.isLocked("wallpaper")
        active: MatusConfig.wallpaper.pauseOnWindow
        checked: MatusConfig.wallpaper.pauseOnWindow
        onToggled: {
            MatusConfig.wallpaper.pauseOnWindow = !MatusConfig.wallpaper.pauseOnWindow;
            MatusLogger.log("Set", "Live wallpaper pause on window: " + MatusConfig.wallpaper.pauseOnWindow);
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "battery_saver"
        title: "Pause on battery"
        subtitle: "Pause playback while running on battery power"
        enabled: MatusConfig.wallpaper.enabled && !MatusGamemodeService.isLocked("wallpaper")
        active: MatusConfig.wallpaper.pauseOnBattery
        checked: MatusConfig.wallpaper.pauseOnBattery
        onToggled: {
            MatusConfig.wallpaper.pauseOnBattery = !MatusConfig.wallpaper.pauseOnBattery;
            MatusLogger.log("Set", "Live wallpaper pause on battery: " + MatusConfig.wallpaper.pauseOnBattery);
        }
    }

    // Wallpaper Engine Section
    HubSectionHeader {
        text: "Wallpaper Engine"
    }

    MatusConnectedRow {
        first: true
        last: true
        interactive: false
        iconName: "handyman"
        title: "Workshop path"
        subtitle: {
            if (root.validationError.length > 0)
                return root.validationError;
            if (MatusWallpaperService.weError && MatusWallpaperService.weError.length > 0)
                return MatusWallpaperService.weError;
            if (MatusConfig.wallpaper.weWorkshopDir && MatusConfig.wallpaper.weWorkshopDir.length > 0)
                return MatusConfig.wallpaper.weWorkshopDir;
            if (MatusWallpaperService.weWorkshopDir && MatusWallpaperService.weWorkshopDir.length > 0)
                return MatusWallpaperService.weWorkshopDir + " (Auto-detected)";
            return "No workshop directory detected (requires steamapps/workshop/content/431960)";
        }

        rightChildren: [
            MatusResetButton {
                isModified: MatusConfig.wallpaper.weWorkshopDir !== ""
                onClicked: root.resetWorkshopDir()
            },
            MatusButton {
                iconName: "folder_open"
                text: "Browse"
                size: MatusButton.Size.S
                customColor: Theming.primary
                customTextColor: Theming.primaryOn
                onClicked: root.pickWorkshopDir()
            }
        ]
    }
}

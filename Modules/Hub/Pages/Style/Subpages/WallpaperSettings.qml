pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    function typeLabel(value) {
        var map = {
            "scheme-tonal-spot": "Tonal spot",
            "scheme-content": "Content",
            "scheme-expressive": "Expressive",
            "scheme-fidelity": "Fidelity",
            "scheme-fruit-salad": "Fruit salad",
            "scheme-monochrome": "Monochrome",
            "scheme-neutral": "Neutral",
            "scheme-rainbow": "Rainbow",
            "scheme-vibrant": "Vibrant",
            "scheme-smart": "Smart"
        };
        return map[value] || value;
    }

    function typeIndex(value) {
        var order = ["scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fidelity", "scheme-fruit-salad", "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-vibrant", "scheme-smart"];
        var idx = order.indexOf(value);
        return idx >= 0 ? idx : 0;
    }

    title: "Wallpaper Settings"
    isSubPage: true

    MatusConnectedRow {
        enabled: MatusConfig.wallpaperEnabled
        first: true
        last: false
        interactive: false
        iconName: "animation"
        title: "Transition"
        active: true
        subtitle: {
            switch (MatusConfig.wallpaperTransition) {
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
                currentIndex: ["random", "fade", "zoomIn", "zoomOut"].indexOf(MatusConfig.wallpaperTransition)
                onSelected: function (index) {
                    MatusConfig.wallpaperTransition = model[index].value;
                    MatusLogger.log("Set", "Wallpaper transition: " + model[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        enabled: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
        visible: !MatusConfig.useCustomGenerator
        first: false
        last: false
        interactive: false
        iconName: "palette"
        title: "Theme mode"
        active: true
        subtitle: MatusConfig.colorScheme === "smart" ? "Smart · " + (Theming.currentTheme === "dark" ? "Dark" : "Light") : MatusConfig.colorScheme === "light" ? "Light" : "Dark"

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: [
                    {
                        text: "Dark",
                        value: "dark"
                    },
                    {
                        text: "Light",
                        value: "light"
                    },
                    {
                        text: "Smart",
                        value: "smart"
                    }
                ]
                currentIndex: ["dark", "light", "smart"].indexOf(MatusConfig.colorScheme)
                onSelected: function (index) {
                    Theming.setThemeMode(model[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        enabled: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
        visible: !MatusConfig.useCustomGenerator
        first: false
        last: false
        interactive: false
        iconName: "invert_colors"
        title: "Scheme type"
        active: true
        subtitle: root.typeLabel(MatusConfig.matugenType)

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: [
                    {
                        text: "Tonal spot",
                        value: "scheme-tonal-spot"
                    },
                    {
                        text: "Content",
                        value: "scheme-content"
                    },
                    {
                        text: "Expressive",
                        value: "scheme-expressive"
                    },
                    {
                        text: "Fidelity",
                        value: "scheme-fidelity"
                    },
                    {
                        text: "Fruit salad",
                        value: "scheme-fruit-salad"
                    },
                    {
                        text: "Monochrome",
                        value: "scheme-monochrome"
                    },
                    {
                        text: "Neutral",
                        value: "scheme-neutral"
                    },
                    {
                        text: "Rainbow",
                        value: "scheme-rainbow"
                    },
                    {
                        text: "Vibrant",
                        value: "scheme-vibrant"
                    },
                    {
                        text: "Smart",
                        value: "scheme-smart"
                    }
                ]
                currentIndex: root.typeIndex(MatusConfig.matugenType)
                onSelected: function (index) {
                    MatusConfig.matugenType = model[index].value;
                    MatusLogger.log("Set", "Matugen scheme type: " + model[index].value);
                    Theming.recolorRequested();
                }
            }
        ]
    }

    MatusConnectedToggleRow {
        enabled: MatusConfig.wallpaperEnabled
        first: false
        last: !MatusConfig.useCustomGenerator
        iconName: "settings"
        title: "Use custom generator"
        subtitle: "Use a custom command instead of matugen"
        active: MatusConfig.useCustomGenerator
        checked: MatusConfig.useCustomGenerator
        onToggled: {
            MatusConfig.useCustomGenerator = !MatusConfig.useCustomGenerator;
            MatusLogger.log("Set", "Use custom generator: " + MatusConfig.useCustomGenerator);
            Theming.recolorRequested();
        }
    }

    MatusTextInputRow {
        enabled: MatusConfig.wallpaperEnabled && MatusConfig.useCustomGenerator
        visible: MatusConfig.useCustomGenerator
        first: false
        last: true
        title: "Color generator"
        subtitle: "Placeholders: $wallpaper, $mode, $output"
        iconName: "terminal"
        active: MatusConfig.wallpaperGenerator.length > 0
        inputText: MatusConfig.wallpaperGenerator
        inputWidth: 240
        isModified: MatusConfig.wallpaperGenerator.length > 0
        onTextSubmitted: function (text) {
            MatusConfig.wallpaperGenerator = text;
            MatusLogger.log("Set", "Custom color generator: " + text);
            Theming.recolorRequested();
        }
        onResetClicked: {
            MatusConfig.wallpaperGenerator = "";
            MatusLogger.log("Set", "Color generator reverted to default (matugen)");
        }
    }
}

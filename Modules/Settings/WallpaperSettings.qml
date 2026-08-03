import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows

Column {
    id: root

    function _typeLabel(value) {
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

    function _typeIndex(value) {
        var order = ["scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fidelity", "scheme-fruit-salad", "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-vibrant", "scheme-smart"];
        var idx = order.indexOf(value);
        return idx >= 0 ? idx : 0;
    }

    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Wallpaper & Theming"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
    }

    // Master switch for the wallpaper manager. When off, no wallpaper surfaces are
    // rendered, no matugen is spawned by Matushell, and the bar widget / picker are
    // hidden. Colors still flow from baked defaults or the existing matugen cache
    // (Theming.colorFile watcher stays active for external matugen runs).
    MatusSettingsRow {
        iconName: "wallpaper"
        title: "Wallpaper manager"
        subtitle: "Render wallpapers and auto-generate colors"
        active: MatusConfig.wallpaperEnabled

        MatusToggleSwitch {
            checked: MatusConfig.wallpaperEnabled
            onToggled: {
                MatusConfig.wallpaperEnabled = !MatusConfig.wallpaperEnabled;
                MatusLogger.log("Set", "Wallpaper manager: " + MatusConfig.wallpaperEnabled);
            }
        }
    }

    // Folder the picker scans for wallpapers. Empty falls back to ~/Pictures/Wallpapers;
    // the picker's FolderListModel reacts to this automatically.
    MatusTextInputRow {
        visible: MatusConfig.wallpaperEnabled
        title: "Folder path"
        subtitle: "Directory to scan for wallpapers"
        iconName: "folder"
        active: MatusConfig.wallpaperDirectory.length > 0
        inputText: MatusConfig.wallpaperDirectory
        inputWidth: 240
        isModified: MatusConfig.wallpaperDirectory.length > 0
        onTextSubmitted: function (text) {
            MatusConfig.wallpaperDirectory = text;
            MatusLogger.log("Set", "Wallpaper folder: " + text);
        }
        onResetClicked: {
            MatusConfig.wallpaperDirectory = "";
            MatusLogger.log("Set", "Wallpaper folder cleared (default ~/Pictures/Wallpapers)");
        }
    }

    // Transition style between wallpapers.
    MatusSettingsRow {
        visible: MatusConfig.wallpaperEnabled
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
            case "slideUp":
                return "Slide up";
            case "slideDown":
                return "Slide down";
            case "slideLeft":
                return "Slide left";
            case "slideRight":
                return "Slide right";
            default:
                return "Random mix of all effects";
            }
        }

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
                },
                {
                    text: "Slide up",
                    value: "slideUp"
                },
                {
                    text: "Slide down",
                    value: "slideDown"
                },
                {
                    text: "Slide left",
                    value: "slideLeft"
                },
                {
                    text: "Slide right",
                    value: "slideRight"
                }
            ]
            currentIndex: ["random", "fade", "zoomIn", "zoomOut", "slideUp", "slideDown", "slideLeft", "slideRight"].indexOf(MatusConfig.wallpaperTransition)
            onSelected: function (index) {
                MatusConfig.wallpaperTransition = model[index].value;
                MatusLogger.log("Set", "Wallpaper transition: " + model[index].value);
            }
        }
    }

    // Preferred matugen color scheme mode. Drives the -m flag (dark|light|smart)
    // for shell-initiated recolors and persists across reboots. "smart" lets
    // matugen auto-detect from the wallpaper. matugen's `current` output stays the
    // source of truth — see Theming.updateAutoTheme() for external-run syncing.
    MatusSettingsRow {
        visible: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
        iconName: "palette"
        title: "Theme mode"
        active: true
        subtitle: MatusConfig.colorScheme === "smart" ? "Smart · " + (Theming.currentTheme === "dark" ? "Dark" : "Light") : MatusConfig.colorScheme === "light" ? "Light" : "Dark"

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
    }

    // Preferred matugen scheme type. Drives the -t flag for shell-initiated
    // recolors and persists across reboots. Defaults to matugen's own default
    // (scheme-tonal-spot). Uses MatusSplitButton since 10 variants would overflow
    // a MatusConnectedButton.
    MatusSettingsRow {
        visible: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
        iconName: "invert_colors"
        title: "Scheme type"
        active: true
        subtitle: root._typeLabel(MatusConfig.matugenType)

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
            currentIndex: root._typeIndex(MatusConfig.matugenType)
            onSelected: function (index) {
                MatusConfig.matugenType = model[index].value;
                MatusLogger.log("Set", "Matugen scheme type: " + model[index].value);
                Theming.recolorRequested();
            }
        }
    }

    // Toggle to use a custom generator command instead of matugen.
    MatusSettingsRow {
        visible: MatusConfig.wallpaperEnabled
        iconName: "settings"
        title: "Use custom generator"
        subtitle: "Use a custom command instead of matugen"
        active: MatusConfig.useCustomGenerator

        MatusToggleSwitch {
            checked: MatusConfig.useCustomGenerator
            onToggled: {
                MatusConfig.useCustomGenerator = !MatusConfig.useCustomGenerator;
                MatusLogger.log("Set", "Use custom generator: " + MatusConfig.useCustomGenerator);
                Theming.recolorRequested();
            }
        }
    }

    // Custom color generator command settings. Runs instead of matugen to produce quickshell.json.
    // Supports $wallpaper, $mode, and $output placeholders.
    MatusTextInputRow {
        visible: MatusConfig.wallpaperEnabled && MatusConfig.useCustomGenerator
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

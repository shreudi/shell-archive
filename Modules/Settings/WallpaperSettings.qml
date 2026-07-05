import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Wallpaper"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
    }

    // Folder the picker scans for wallpapers. Empty falls back to ~/Pictures/Wallpapers;
    // the picker's FolderListModel reacts to this automatically.
    MatusTextInputRow {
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
        iconName: "animation"
        title: "Transition"
        active: MatusConfig.wallpaperTransition !== "random"
        subtitle: {
            switch (MatusConfig.wallpaperTransition) {
            case "fade":
                return "Cross-fade only";
            case "zoom":
                return "Random zoom in/out";
            case "slide":
                return "Random slide direction";
            default:
                return "Random mix of all effects";
            }
        }

        MatusConnectedButton {
            mode: MatusConnectedButton.Mode.TextOnly
            model: ["Random", "Fade", "Zoom", "Slide"]
            currentIndex: ["random", "fade", "zoom", "slide"].indexOf(MatusConfig.wallpaperTransition)
            onSelected: function (index) {
                var modes = ["random", "fade", "zoom", "slide"];
                MatusConfig.wallpaperTransition = modes[index];
                MatusLogger.log("Set", "Wallpaper transition: " + modes[index]);
            }
        }
    }

    // Preferred matugen color scheme mode. Drives the -m flag for shell-initiated
    // recolors and persists across reboots. matugen's `current` output stays the
    // source of truth — see Theming.updateAutoTheme() for external-run syncing.
    MatusSettingsRow {
        iconName: "palette"
        title: "Theme mode"
        active: true
        subtitle: MatusConfig.colorScheme === "light" ? "Light" : "Dark"

        MatusConnectedButton {
            mode: MatusConnectedButton.Mode.TextOnly
            model: ["Dark", "Light"]
            currentIndex: MatusConfig.colorScheme === "light" ? 1 : 0
            onSelected: function (index) {
                Theming.setThemeMode(index === 1 ? "light" : "dark");
            }
        }
    }
}

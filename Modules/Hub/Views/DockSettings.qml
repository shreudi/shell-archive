import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Dock & Launcher"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
    }

    MatusSettingsRow {
        iconName: "dock"
        title: "Enable dock"
        subtitle: "Show applications dock at the bottom of the screen"
        active: MatusConfig.dockEnabled

        MatusToggleSwitch {
            checked: MatusConfig.dockEnabled
            onToggled: {
                MatusConfig.dockEnabled = !MatusConfig.dockEnabled;
                MatusLogger.log("Set", "Dock enabled: " + MatusConfig.dockEnabled);
            }
        }
    }

    MatusSettingsRow {
        iconName: "palette"
        title: "Dock Icon Style"
        active: MatusConfig.dockIconStyle !== 0
        subtitle: {
            if (MatusConfig.dockIconStyle === 0)
                return "Show all dock icons with their original colors";

            if (MatusConfig.dockIconStyle === 1)
                return "Tint dock icons with the primary theme color";

            return "Render dock icons in high-contrast monochrome tint";
        }
        visible: MatusConfig.dockEnabled

        MatusConnectedButton {
            mode: MatusConnectedButton.Mode.TextOnly
            model: ["Normal", "Tint", "Mono"]
            currentIndex: MatusConfig.dockIconStyle
            onSelected: function (index) {
                MatusConfig.dockIconStyle = index;
                MatusLogger.log("Set", "Dock icon style: " + index);
            }
        }
    }

    MatusSettingsRow {
        iconName: "push_pin"
        title: "Pin dock"
        subtitle: "Keep the dock always visible instead of auto-hiding"
        active: MatusConfig.dockPinned
        visible: MatusConfig.dockEnabled

        MatusToggleSwitch {
            checked: MatusConfig.dockPinned
            onToggled: {
                MatusConfig.dockPinned = !MatusConfig.dockPinned;
                MatusLogger.log("Set", "Dock pinned: " + MatusConfig.dockPinned);
            }
        }
    }

    MatusTextInputRow {
        id: pinnedAppsRow

        width: parent.width
        visible: MatusConfig.dockEnabled
        iconName: "apps"
        title: "Pinned applications"
        subtitle: "Comma-separated list of application desktop IDs"
        active: isModified
        inputWidth: 300
        inputText: MatusConfig.dockPinnedApps.join(", ")
        isModified: JSON.stringify(MatusConfig.dockPinnedApps) !== JSON.stringify(MatusConfig.defaults.dockPinnedApps)
        onTextSubmitted: function (text) {
            let list = text.split(",").map(item => {
                return item.trim();
            }).filter(item => {
                return item.length > 0;
            });
            MatusConfig.dockPinnedApps = list;
            MatusLogger.log("Set", "Dock pinned apps: " + JSON.stringify(list));
        }
        onResetClicked: {
            MatusConfig.dockPinnedApps = MatusConfig.defaults.dockPinnedApps;
            MatusLogger.log("Set", "Dock pinned apps reset to defaults");
        }
    }
}

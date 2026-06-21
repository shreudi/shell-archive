import QtQuick
import qs.Core
import qs.Components

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Dock & Launcher"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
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
        title: "Tinted icons"
        active: MatusConfig.dockTintIcons
        subtitle: MatusConfig.dockTintIcons ? "App icons use primary color tint" : "App icons show their original colors"
        visible: MatusConfig.dockEnabled

        MatusToggleSwitch {
            checked: MatusConfig.dockTintIcons
            onToggled: {
                MatusConfig.dockTintIcons = !MatusConfig.dockTintIcons;
                MatusLogger.log("Set", "Dock tint icons: " + MatusConfig.dockTintIcons);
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
        inputWidth: 300
        inputText: MatusConfig.dockPinnedApps.join(", ")
        isModified: JSON.stringify(MatusConfig.dockPinnedApps) !== JSON.stringify(MatusConfig.defaults.dockPinnedApps)

        onTextSubmitted: function(text) {
            let list = text.split(",").map(item => item.trim()).filter(item => item.length > 0);
            MatusConfig.dockPinnedApps = list;
            MatusLogger.log("Set", "Dock pinned apps: " + JSON.stringify(list));
        }

        onResetClicked: {
            MatusConfig.dockPinnedApps = MatusConfig.defaults.dockPinnedApps;
            MatusLogger.log("Set", "Dock pinned apps reset to defaults");
        }
    }
}

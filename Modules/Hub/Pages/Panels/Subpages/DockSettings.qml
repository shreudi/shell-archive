import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Dock & Launcher"
    isSubPage: true

    MatusToggleRow {
        first: true
        last: !MatusConfig.dockEnabled
        iconName: "dock"
        title: "Enable dock"
        subtitle: "Show applications dock at the bottom of the screen"
        active: MatusConfig.dockEnabled
        checked: MatusConfig.dockEnabled
        onToggled: {
            MatusConfig.dockEnabled = !MatusConfig.dockEnabled;
            MatusLogger.log("Set", "Dock enabled: " + MatusConfig.dockEnabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.dockEnabled
        first: false
        last: false
        interactive: false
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

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Normal", "Tint", "Mono"]
                currentIndex: MatusConfig.dockIconStyle
                onSelected: function (index) {
                    MatusConfig.dockIconStyle = index;
                    MatusLogger.log("Set", "Dock icon style: " + index);
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.dockEnabled
        first: false
        last: false
        iconName: "push_pin"
        title: "Pin dock"
        subtitle: "Keep the dock always visible instead of auto-hiding"
        active: MatusConfig.dockPinned
        checked: MatusConfig.dockPinned
        onToggled: {
            MatusConfig.dockPinned = !MatusConfig.dockPinned;
            MatusLogger.log("Set", "Dock pinned: " + MatusConfig.dockPinned);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.dockEnabled
        first: false
        last: false
        iconName: "keep"
        title: "Show pin button"
        subtitle: "Show a quick pin toggle at the start of the dock"
        active: MatusConfig.dockShowPinButton
        checked: MatusConfig.dockShowPinButton
        onToggled: {
            MatusConfig.dockShowPinButton = !MatusConfig.dockShowPinButton;
            MatusLogger.log("Set", "Dock pin button: " + MatusConfig.dockShowPinButton);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.dockEnabled
        first: false
        last: false
        iconName: "apps"
        title: "Show launcher button"
        subtitle: "Show a button that opens the app launcher at the end of the dock"
        active: MatusConfig.dockShowLauncherButton
        checked: MatusConfig.dockShowLauncherButton
        onToggled: {
            MatusConfig.dockShowLauncherButton = !MatusConfig.dockShowLauncherButton;
            MatusLogger.log("Set", "Dock launcher button: " + MatusConfig.dockShowLauncherButton);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.dockEnabled
        first: false
        last: false
        iconName: "visibility"
        title: "Window previews"
        subtitle: "Hover a dock icon to peek at its open windows"
        active: MatusConfig.dockPreviewEnabled
        checked: MatusConfig.dockPreviewEnabled
        onToggled: {
            MatusConfig.dockPreviewEnabled = !MatusConfig.dockPreviewEnabled;
            MatusLogger.log("Set", "Dock previews: " + MatusConfig.dockPreviewEnabled);
        }
    }

    MatusTextInputRow {
        id: pinnedAppsRow

        visible: MatusConfig.dockEnabled
        first: false
        last: true
        width: parent.width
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

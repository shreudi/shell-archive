import QtQuick
import qs.Core
import qs.Components

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "System Tray"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }

    MatusSettingsRow {
        iconName: "expand"
        title: "Compact system tray"
        active: MatusConfig.barTrayCompact
        subtitle: MatusConfig.barTrayCompact ? "Collapse tray icons into an arrow" : "Show all tray icons on the bar"

        MatusToggleSwitch {
            checked: MatusConfig.barTrayCompact
            onToggled: {
                MatusConfig.barTrayCompact = !MatusConfig.barTrayCompact;
                MatusLogger.log("Set", "Compact tray: " + MatusConfig.barTrayCompact);
            }
        }
    }

    MatusSettingsRow {
        iconName: "palette"
        title: "Tinted icons"
        active: MatusConfig.barTrayTintIcons
        subtitle: MatusConfig.barTrayTintIcons ? "App icons use primary color tint" : "App icons show their original colors"

        MatusToggleSwitch {
            checked: MatusConfig.barTrayTintIcons
            onToggled: {
                MatusConfig.barTrayTintIcons = !MatusConfig.barTrayTintIcons;
                MatusLogger.log("Set", "Tray tint icons: " + MatusConfig.barTrayTintIcons);
            }
        }
    }
}

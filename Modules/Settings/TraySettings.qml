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
        title: "Tray Icon Style"
        active: MatusConfig.barTrayIconStyle !== 0
        subtitle: {
            if (MatusConfig.barTrayIconStyle === 0) return "Show all tray icons with their original colors";
            if (MatusConfig.barTrayIconStyle === 1) return "Tint tray icons with the primary theme color";
            return "Render tray icons in high-contrast monochrome tint";
        }

        MatusConnectedButton {
            model: ["Normal", "Tint", "Mono"]
            currentIndex: MatusConfig.barTrayIconStyle
            onSelected: function(index) {
                MatusConfig.barTrayIconStyle = index;
                MatusLogger.log("Set", "Tray icon style: " + index);
            }
        }
    }
}

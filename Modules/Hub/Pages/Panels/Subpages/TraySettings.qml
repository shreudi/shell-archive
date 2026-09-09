import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "System Tray Settings"
    isSubPage: true

    MatusToggleRow {
        first: true
        last: false
        iconName: "expand"
        title: "Compact system tray"
        active: MatusConfig.bar.trayCompact
        subtitle: MatusConfig.bar.trayCompact ? "Collapse tray icons into an arrow" : "Show all tray icons on the bar"
        checked: MatusConfig.bar.trayCompact
        onToggled: {
            MatusConfig.bar.trayCompact = !MatusConfig.bar.trayCompact;
            MatusLogger.log("Set", "Compact tray: " + MatusConfig.bar.trayCompact);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.bar.trayCompact
        first: false
        last: false
        iconName: "ads_click"
        title: "Click to expand"
        active: MatusConfig.bar.trayClickExpand
        subtitle: MatusConfig.bar.trayClickExpand ? "Expand tray on click instead of hover" : "Expand tray on hover"
        checked: MatusConfig.bar.trayClickExpand
        onToggled: {
            MatusConfig.bar.trayClickExpand = !MatusConfig.bar.trayClickExpand;
            MatusLogger.log("Set", "Tray click expand: " + MatusConfig.bar.trayClickExpand);
        }
    }

    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        iconName: "palette"
        title: "Tray Icon Style"
        active: MatusConfig.bar.trayIconStyle !== 0
        subtitle: {
            if (MatusConfig.bar.trayIconStyle === 0)
                return "Show all tray icons with their original colors";

            if (MatusConfig.bar.trayIconStyle === 1)
                return "Tint tray icons with the primary theme color";

            return "Render tray icons in high-contrast monochrome tint";
        }

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Normal", "Tint", "Mono"]
                currentIndex: MatusConfig.bar.trayIconStyle
                onSelected: function (index) {
                    MatusConfig.bar.trayIconStyle = index;
                    MatusLogger.log("Set", "Tray icon style: " + index);
                }
            }
        ]
    }
}

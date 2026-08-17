import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "System Tray Settings"
    isSubPage: true

    MatusConnectedToggleRow {
        first: true
        last: false
        iconName: "expand"
        title: "Compact system tray"
        active: MatusConfig.barTrayCompact
        subtitle: MatusConfig.barTrayCompact ? "Collapse tray icons into an arrow" : "Show all tray icons on the bar"
        checked: MatusConfig.barTrayCompact
        onToggled: {
            MatusConfig.barTrayCompact = !MatusConfig.barTrayCompact;
            MatusLogger.log("Set", "Compact tray: " + MatusConfig.barTrayCompact);
        }
    }

    MatusConnectedToggleRow {
        visible: MatusConfig.barTrayCompact
        first: false
        last: false
        iconName: "ads_click"
        title: "Click to expand"
        active: MatusConfig.barTrayClickExpand
        subtitle: MatusConfig.barTrayClickExpand ? "Expand tray on click instead of hover" : "Expand tray on hover"
        checked: MatusConfig.barTrayClickExpand
        onToggled: {
            MatusConfig.barTrayClickExpand = !MatusConfig.barTrayClickExpand;
            MatusLogger.log("Set", "Tray click expand: " + MatusConfig.barTrayClickExpand);
        }
    }

    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        iconName: "palette"
        title: "Tray Icon Style"
        active: MatusConfig.barTrayIconStyle !== 0
        subtitle: {
            if (MatusConfig.barTrayIconStyle === 0)
                return "Show all tray icons with their original colors";

            if (MatusConfig.barTrayIconStyle === 1)
                return "Tint tray icons with the primary theme color";

            return "Render tray icons in high-contrast monochrome tint";
        }

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Normal", "Tint", "Mono"]
                currentIndex: MatusConfig.barTrayIconStyle
                onSelected: function (index) {
                    MatusConfig.barTrayIconStyle = index;
                    MatusLogger.log("Set", "Tray icon style: " + index);
                }
            }
        ]
    }
}

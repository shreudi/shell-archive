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
        active: MatusConfig.bar.widgets.tray.compact
        subtitle: MatusConfig.bar.widgets.tray.compact ? "Collapse tray icons into an arrow" : "Show all tray icons on the bar"
        checked: MatusConfig.bar.widgets.tray.compact
        onToggled: {
            MatusConfig.bar.widgets.tray.compact = !MatusConfig.bar.widgets.tray.compact;
            MatusLogger.log("Set", "Compact tray: " + MatusConfig.bar.widgets.tray.compact);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.bar.widgets.tray.compact
        first: false
        last: false
        iconName: "ads_click"
        title: "Click to expand"
        active: MatusConfig.bar.widgets.tray.clickExpand
        subtitle: MatusConfig.bar.widgets.tray.clickExpand ? "Expand tray on click instead of hover" : "Expand tray on hover"
        checked: MatusConfig.bar.widgets.tray.clickExpand
        onToggled: {
            MatusConfig.bar.widgets.tray.clickExpand = !MatusConfig.bar.widgets.tray.clickExpand;
            MatusLogger.log("Set", "Tray click expand: " + MatusConfig.bar.widgets.tray.clickExpand);
        }
    }

    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        iconName: "palette"
        title: "Tray Icon Style"
        active: MatusConfig.bar.widgets.tray.iconStyle !== 0
        subtitle: {
            if (MatusConfig.bar.widgets.tray.iconStyle === 0)
                return "Show all tray icons with their original colors";

            if (MatusConfig.bar.widgets.tray.iconStyle === 1)
                return "Tint tray icons with the primary theme color";

            return "Render tray icons in high-contrast monochrome tint";
        }

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Normal", "Tint", "Mono"]
                currentIndex: MatusConfig.bar.widgets.tray.iconStyle
                onSelected: function (index) {
                    MatusConfig.bar.widgets.tray.iconStyle = index;
                    MatusLogger.log("Set", "Tray icon style: " + index);
                }
            }
        ]
    }
}

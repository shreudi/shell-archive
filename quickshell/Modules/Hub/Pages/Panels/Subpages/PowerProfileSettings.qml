import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Power Profile"
    isSubPage: true

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        iconName: "interests"
        title: "Widget style"
        active: true
        subtitle: MatusConfig.bar.widgets.powerProfile.style === "material" ? "Capsule gauge with shape-morphing profile chip" : "Plain status glyphs, no containers"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Simple", "Material"]
                currentIndex: MatusConfig.bar.widgets.powerProfile.style === "material" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "material" : "simple";
                    MatusConfig.bar.widgets.powerProfile.style = style;
                    MatusLogger.log("Set", "Power profile widget style: " + style);
                }
            }
        ]
    }

    MatusConnectedRow {
        first: false
        last: false
        interactive: false
        iconName: "battery_charging_full"
        title: "Indicators"
        active: true
        subtitle: MatusConfig.bar.widgets.powerProfile.display === "auto" ? "One indicator: battery on laptops, profile circle on desktops" : "Battery gauge and profile chip together"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Both", "Auto"]
                currentIndex: MatusConfig.bar.widgets.powerProfile.display === "auto" ? 1 : 0
                onSelected: function (index) {
                    const display = index === 1 ? "auto" : "both";
                    MatusConfig.bar.widgets.powerProfile.display = display;
                    MatusLogger.log("Set", "Power profile indicators: " + display);
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "percent"
        title: "Show battery percentage"
        subtitle: "Percentage digits next to the battery indicator"
        checked: MatusConfig.bar.widgets.powerProfile.showPercentage
        onToggled: {
            MatusConfig.bar.widgets.powerProfile.showPercentage = !MatusConfig.bar.widgets.powerProfile.showPercentage;
            MatusLogger.log("Set", "Battery percentage: " + MatusConfig.bar.widgets.powerProfile.showPercentage);
        }
    }
}

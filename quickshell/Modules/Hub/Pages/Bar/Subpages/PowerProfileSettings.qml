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

    MatusToggleRow {
        first: false
        last: false
        iconName: "battery_saver"
        title: "Battery only"
        active: MatusConfig.bar.widgets.powerProfile.batteryOnly
        subtitle: "Hide the power profile chip when a battery is present"
        checked: MatusConfig.bar.widgets.powerProfile.batteryOnly
        onToggled: {
            MatusConfig.bar.widgets.powerProfile.batteryOnly = !MatusConfig.bar.widgets.powerProfile.batteryOnly;
            MatusLogger.log("Set", "Power profile battery only: " + MatusConfig.bar.widgets.powerProfile.batteryOnly);
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "percent"
        title: "Show battery percentage"
        active: MatusConfig.bar.widgets.powerProfile.showPercentage
        subtitle: "Percentage digits next to the battery indicator"
        checked: MatusConfig.bar.widgets.powerProfile.showPercentage
        onToggled: {
            MatusConfig.bar.widgets.powerProfile.showPercentage = !MatusConfig.bar.widgets.powerProfile.showPercentage;
            MatusLogger.log("Set", "Battery percentage: " + MatusConfig.bar.widgets.powerProfile.showPercentage);
        }
    }
}

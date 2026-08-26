import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Workspace Settings"
    isSubPage: true

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        active: true
        iconName: "palette"
        title: "Workspace indicator style"
        subtitle: {
            if (MatusConfig.wsStyle === "material")
                return "Material-style shapes: workspace indicator slides across random M3 morphing shapes";

            return "Gnome-style dots: active workspace expands as an active pill";
        }

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Material", "Gnome"]
                currentIndex: MatusConfig.wsStyle === "material" ? 0 : 1
                onSelected: function (index) {
                    var value = index === 0 ? "material" : "gnome";
                    MatusConfig.wsStyle = value;
                    MatusLogger.log("Set", "Workspace indicator style: " + value);
                }
            }
        ]
    }

    MatusConnectedStepperRow {
        first: false
        last: true
        title: "Minimum workspaces"
        subtitle: MatusConfig.wsStyle === "material" ? "Always-visible workspace slots (material style shows at most 6)" : "Always-visible workspace slots"
        iconName: "apps"
        value: MatusConfig.wsMinCount
        from: 1
        to: 9
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.wsMinCount = newValue;
            MatusLogger.log("Set", "Workspace min count: " + newValue);
        }
    }
}

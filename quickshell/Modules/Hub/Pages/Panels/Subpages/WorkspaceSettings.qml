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
            if (MatusConfig.appearance.wsStyle === "material")
                return "Material-style shapes: workspace indicator slides across random M3 morphing shapes";

            if (MatusConfig.appearance.wsStyle === "index")
                return "Index-style numerals: the active workspace is simply written larger";

            return "Gnome-style dots: active workspace expands as an active pill";
        }

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Material", "Gnome", "Index"]
                currentIndex: MatusConfig.appearance.wsStyle === "material" ? 0 : MatusConfig.appearance.wsStyle === "index" ? 2 : 1
                onSelected: function (index) {
                    var value = index === 0 ? "material" : index === 2 ? "index" : "gnome";
                    MatusConfig.appearance.wsStyle = value;
                    MatusLogger.log("Set", "Workspace indicator style: " + value);
                }
            }
        ]
    }

    MatusStepperRow {
        first: false
        last: true
        title: "Minimum workspaces"
        subtitle: MatusConfig.appearance.wsStyle === "material" ? "Always-visible workspace slots (material style shows at most 6)" : "Always-visible workspace slots"
        iconName: "apps"
        value: MatusConfig.appearance.wsMinCount
        from: 1
        to: 9
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.appearance.wsMinCount = newValue;
            MatusLogger.log("Set", "Workspace min count: " + newValue);
        }
    }
}

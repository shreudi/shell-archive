import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Power Menu Settings"
    isSubPage: true

    MatusConnectedRow {
        first: true
        last: true
        interactive: false
        active: true
        iconName: "power_settings_new"
        title: "Bar toggle look"
        subtitle: MatusConfig.appearance.powerMenuLook === "material" ? "Expressive circle chip with Material cookie button" : "Bare icon on the bar slot"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Simple", "Material"]
                currentIndex: MatusConfig.appearance.powerMenuLook === "material" ? 1 : 0
                onSelected: function (index) {
                    MatusConfig.appearance.powerMenuLook = index === 1 ? "material" : "simple";
                    MatusLogger.log("Set", "Power menu look: " + MatusConfig.appearance.powerMenuLook);
                }
            }
        ]
    }
}

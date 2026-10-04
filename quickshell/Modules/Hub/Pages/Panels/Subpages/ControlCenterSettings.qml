import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Control Center Settings"
    isSubPage: true

    MatusConnectedRow {
        first: true
        last: true
        interactive: false
        active: true
        iconName: "tune"
        title: "Bar toggle look"
        subtitle: MatusConfig.bar.widgets.controlCenter.style === "material" ? "ii Dashboard Panel Button indicator row" : "Status icons, dot spacer, and primary action glyphs"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Simple", "Material"]
                currentIndex: MatusConfig.bar.widgets.controlCenter.style === "material" ? 1 : 0
                onSelected: function (index) {
                    MatusConfig.bar.widgets.controlCenter.style = index === 1 ? "material" : "simple";
                    MatusLogger.log("Set", "Control Center toggle look: " + MatusConfig.bar.widgets.controlCenter.style);
                }
            }
        ]
    }
}

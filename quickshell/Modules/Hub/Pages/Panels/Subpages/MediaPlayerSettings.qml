import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Media Player Settings"
    isSubPage: true

    HubSectionHeader {
        text: "Styling"
        first: true
    }

    MatusConnectedRow {
        first: true
        last: true
        interactive: false
        iconName: "palette"
        title: "Ring style"
        active: true
        subtitle: (MatusConfig.bar.widgets.mediaPlayer?.ringStyle ?? "outline") === "filled" ? "Solid disc with a pie-slice fill" : "Gapped progress arcs with round caps"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Filled", "Outline"]
                currentIndex: (MatusConfig.bar.widgets.mediaPlayer?.ringStyle ?? "outline") === "outline" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 0 ? "filled" : "outline";
                    if (MatusConfig.bar.widgets.mediaPlayer)
                        MatusConfig.bar.widgets.mediaPlayer.ringStyle = style;
                    MatusLogger.log("Set", "Media player ring style: " + style);
                }
            }
        ]
    }
}

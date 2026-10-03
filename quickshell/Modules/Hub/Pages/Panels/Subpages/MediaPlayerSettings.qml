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
        subtitle: {
            const style = MatusConfig.bar.widgets.mediaPlayer?.ringStyle ?? "outline";
            if (style === "filled")
                return "Solid disc with a pie-slice fill";
            if (style === "material")
                return "Album art, track info and transport buttons";
            return "Gapped progress arcs with round caps";
        }

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Filled", "Outline", "Material"]
                currentIndex: {
                    const style = MatusConfig.bar.widgets.mediaPlayer?.ringStyle ?? "outline";
                    return style === "filled" ? 0 : style === "material" ? 2 : 1;
                }
                onSelected: function (index) {
                    const style = ["filled", "outline", "material"][index];
                    if (MatusConfig.bar.widgets.mediaPlayer)
                        MatusConfig.bar.widgets.mediaPlayer.ringStyle = style;
                    MatusLogger.log("Set", "Media player ring style: " + style);
                }
            }
        ]
    }
}

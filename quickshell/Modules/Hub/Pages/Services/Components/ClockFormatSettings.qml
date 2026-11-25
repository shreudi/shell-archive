import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Central clock format, single source for every clock surface (bar, island,
// dashboard, world clock, background clocks, lockscreen). AlarmTab ignores it.
ColumnLayout {
    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    HubSectionHeader {
        first: true
        text: "Clock"
    }

    MatusConnectedRow {
        first: true
        last: true
        interactive: false
        iconName: "schedule"
        title: "Clock format"
        active: true
        subtitle: MatusConfig.services.clock.format === "hh:mm" ? "24-hour clock" : MatusConfig.services.clock.format === "h:mm ap" ? "12-hour with am/pm" : "12-hour with AM/PM"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["24h", "am/pm", "AM/PM"]
                currentIndex: MatusConfig.services.clock.format === "hh:mm" ? 0 : MatusConfig.services.clock.format === "h:mm ap" ? 1 : 2
                onSelected: function (index) {
                    const format = index === 0 ? "hh:mm" : index === 1 ? "h:mm ap" : "h:mm AP"
                    MatusConfig.services.clock.format = format
                    MatusLogger.log("Set", "Clock format: " + format)
                }
            }
        ]
    }
}

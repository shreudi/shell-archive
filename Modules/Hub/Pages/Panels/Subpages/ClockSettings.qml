import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Clock"
    isSubPage: true

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        iconName: "schedule"
        title: "Clock format"
        active: true
        subtitle: MatusConfig.bar.widgets.clock.format === "hh:mm" ? "24-hour clock" : MatusConfig.bar.widgets.clock.format === "h:mm ap" ? "12-hour with am/pm" : "12-hour with AM/PM"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["24h", "am/pm", "AM/PM"]
                currentIndex: MatusConfig.bar.widgets.clock.format === "hh:mm" ? 0 : MatusConfig.bar.widgets.clock.format === "h:mm ap" ? 1 : 2
                onSelected: function (index) {
                    const format = index === 0 ? "hh:mm" : index === 1 ? "h:mm ap" : "h:mm AP";
                    MatusConfig.bar.widgets.clock.format = format;
                    MatusLogger.log("Set", "Clock format: " + format);
                }
            }
        ]
    }

    MatusConnectedRow {
        first: false
        last: MatusConfig.bar.widgets.clock.style === "pixel"
        interactive: false
        iconName: "interests"
        title: "Clock style"
        active: true
        subtitle: MatusConfig.bar.widgets.clock.style === "material" ? "M3 pill form" : MatusConfig.bar.widgets.clock.style === "pixel" ? "Google Pixel digits" : "Plain text"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Text", "Material", "Pixel"]
                currentIndex: MatusConfig.bar.widgets.clock.style === "material" ? 1 : MatusConfig.bar.widgets.clock.style === "pixel" ? 2 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "material" : index === 2 ? "pixel" : "text";
                    MatusConfig.bar.widgets.clock.style = style;
                    MatusLogger.log("Set", "Clock style: " + style);
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: MatusConfig.bar.widgets.clock.style !== "material"
        iconName: "date_range"
        title: "Show date in clock"
        visible: MatusConfig.bar.widgets.clock.style !== "pixel"
        active: MatusConfig.bar.widgets.clock.showDate
        subtitle: MatusConfig.bar.widgets.clock.showDate ? "Date shown before the time" : "Time only"
        checked: MatusConfig.bar.widgets.clock.showDate
        onToggled: {
            MatusConfig.bar.widgets.clock.showDate = !MatusConfig.bar.widgets.clock.showDate;
            MatusLogger.log("Set", "Clock show date: " + MatusConfig.bar.widgets.clock.showDate);
        }
    }

    MatusToggleRow {
        id: pillBackgroundRow

        visible: MatusConfig.bar.widgets.clock.style === "material"
        first: false
        last: false
        iconName: "calendar_month"
        title: "Pill background"
        active: MatusConfig.bar.widgets.clock.pillBackground
        subtitle: MatusConfig.bar.widgets.clock.pillBackground ? "Date and time wrapped in a pill" : "Content floats freely"
        checked: MatusConfig.bar.widgets.clock.pillBackground
        onToggled: {
            MatusConfig.bar.widgets.clock.pillBackground = !MatusConfig.bar.widgets.clock.pillBackground;
            MatusLogger.log("Set", "Clock pill background: " + MatusConfig.bar.widgets.clock.pillBackground);
        }
    }

    MatusConnectedRow {
        id: pillSideRow

        visible: MatusConfig.bar.widgets.clock.style === "material"
        first: false
        last: true
        interactive: false
        iconName: "swap_horiz"
        title: "Pill side"
        active: true
        subtitle: MatusConfig.bar.widgets.clock.pillSide === "left" ? "Time pill on the left of the date" : "Time pill on the right of the date"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Left", "Right"]
                currentIndex: MatusConfig.bar.widgets.clock.pillSide === "left" ? 0 : 1
                onSelected: function (index) {
                    const side = index === 0 ? "left" : "right";
                    MatusConfig.bar.widgets.clock.pillSide = side;
                    MatusLogger.log("Set", "Clock pill side: " + side);
                }
            }
        ]
    }
}

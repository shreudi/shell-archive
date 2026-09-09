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
        subtitle: MatusConfig.bar.clock.format === "hh:mm" ? "24-hour clock" : MatusConfig.bar.clock.format === "h:mm ap" ? "12-hour with am/pm" : "12-hour with AM/PM"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["24h", "am/pm", "AM/PM"]
                currentIndex: MatusConfig.bar.clock.format === "hh:mm" ? 0 : MatusConfig.bar.clock.format === "h:mm ap" ? 1 : 2
                onSelected: function (index) {
                    const format = index === 0 ? "hh:mm" : index === 1 ? "h:mm ap" : "h:mm AP";
                    MatusConfig.bar.clock.format = format;
                    MatusLogger.log("Set", "Clock format: " + format);
                }
            }
        ]
    }

    MatusConnectedRow {
        first: false
        last: MatusConfig.bar.clock.style === "pixel"
        interactive: false
        iconName: "interests"
        title: "Clock style"
        active: true
        subtitle: MatusConfig.bar.clock.style === "material" ? "M3 pill form" : MatusConfig.bar.clock.style === "pixel" ? "Google Pixel digits" : "Plain text"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Text", "Material", "Pixel"]
                currentIndex: MatusConfig.bar.clock.style === "material" ? 1 : MatusConfig.bar.clock.style === "pixel" ? 2 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "material" : index === 2 ? "pixel" : "text";
                    MatusConfig.bar.clock.style = style;
                    MatusLogger.log("Set", "Clock style: " + style);
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: MatusConfig.bar.clock.style !== "material"
        iconName: "date_range"
        title: "Show date in clock"
        visible: MatusConfig.bar.clock.style !== "pixel"
        active: MatusConfig.bar.clock.showDate
        subtitle: MatusConfig.bar.clock.showDate ? "Date shown before the time" : "Time only"
        checked: MatusConfig.bar.clock.showDate
        onToggled: {
            MatusConfig.bar.clock.showDate = !MatusConfig.bar.clock.showDate;
            MatusLogger.log("Set", "Clock show date: " + MatusConfig.bar.clock.showDate);
        }
    }

    MatusToggleRow {
        id: pillBackgroundRow

        visible: MatusConfig.bar.clock.style === "material"
        first: false
        last: false
        iconName: "calendar_month"
        title: "Pill background"
        active: MatusConfig.bar.clock.pillBackground
        subtitle: MatusConfig.bar.clock.pillBackground ? "Date and time wrapped in a pill" : "Content floats freely"
        checked: MatusConfig.bar.clock.pillBackground
        onToggled: {
            MatusConfig.bar.clock.pillBackground = !MatusConfig.bar.clock.pillBackground;
            MatusLogger.log("Set", "Clock pill background: " + MatusConfig.bar.clock.pillBackground);
        }
    }

    MatusConnectedRow {
        id: pillSideRow

        visible: MatusConfig.bar.clock.style === "material"
        first: false
        last: true
        interactive: false
        iconName: "swap_horiz"
        title: "Pill side"
        active: true
        subtitle: MatusConfig.bar.clock.pillSide === "left" ? "Time pill on the left of the date" : "Time pill on the right of the date"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Left", "Right"]
                currentIndex: MatusConfig.bar.clock.pillSide === "left" ? 0 : 1
                onSelected: function (index) {
                    const side = index === 0 ? "left" : "right";
                    MatusConfig.bar.clock.pillSide = side;
                    MatusLogger.log("Set", "Clock pill side: " + side);
                }
            }
        ]
    }
}

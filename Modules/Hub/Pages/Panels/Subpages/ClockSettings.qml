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
        subtitle: MatusConfig.clockFormat === "hh:mm" ? "24-hour clock" : MatusConfig.clockFormat === "h:mm ap" ? "12-hour with am/pm" : "12-hour with AM/PM"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["24h", "am/pm", "AM/PM"]
                currentIndex: MatusConfig.clockFormat === "hh:mm" ? 0 : MatusConfig.clockFormat === "h:mm ap" ? 1 : 2
                onSelected: function (index) {
                    const format = index === 0 ? "hh:mm" : index === 1 ? "h:mm ap" : "h:mm AP";
                    MatusConfig.clockFormat = format;
                    MatusLogger.log("Set", "Clock format: " + format);
                }
            }
        ]
    }

    MatusConnectedRow {
        first: false
        last: MatusConfig.clockStyle === "pixel"
        interactive: false
        iconName: "interests"
        title: "Clock style"
        active: true
        subtitle: MatusConfig.clockStyle === "material" ? "M3 pill form" : MatusConfig.clockStyle === "pixel" ? "Google Pixel digits" : "Plain text"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Text", "Material", "Pixel"]
                currentIndex: MatusConfig.clockStyle === "material" ? 1 : MatusConfig.clockStyle === "pixel" ? 2 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "material" : index === 2 ? "pixel" : "text";
                    MatusConfig.clockStyle = style;
                    MatusLogger.log("Set", "Clock style: " + style);
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: MatusConfig.clockStyle !== "material"
        iconName: "date_range"
        title: "Show date in clock"
        visible: MatusConfig.clockStyle !== "pixel"
        active: MatusConfig.clockShowDate
        subtitle: MatusConfig.clockShowDate ? "Date shown before the time" : "Time only"
        checked: MatusConfig.clockShowDate
        onToggled: {
            MatusConfig.clockShowDate = !MatusConfig.clockShowDate;
            MatusLogger.log("Set", "Clock show date: " + MatusConfig.clockShowDate);
        }
    }

    MatusToggleRow {
        id: pillBackgroundRow

        visible: MatusConfig.clockStyle === "material"
        first: false
        last: false
        iconName: "calendar_month"
        title: "Pill background"
        active: MatusConfig.clockPillBackground
        subtitle: MatusConfig.clockPillBackground ? "Date and time wrapped in a pill" : "Content floats freely"
        checked: MatusConfig.clockPillBackground
        onToggled: {
            MatusConfig.clockPillBackground = !MatusConfig.clockPillBackground;
            MatusLogger.log("Set", "Clock pill background: " + MatusConfig.clockPillBackground);
        }
    }

    MatusConnectedRow {
        id: pillSideRow

        visible: MatusConfig.clockStyle === "material"
        first: false
        last: true
        interactive: false
        iconName: "swap_horiz"
        title: "Pill side"
        active: true
        subtitle: MatusConfig.clockPillSide === "left" ? "Time pill on the left of the date" : "Time pill on the right of the date"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Left", "Right"]
                currentIndex: MatusConfig.clockPillSide === "left" ? 0 : 1
                onSelected: function (index) {
                    const side = index === 0 ? "left" : "right";
                    MatusConfig.clockPillSide = side;
                    MatusLogger.log("Set", "Clock pill side: " + side);
                }
            }
        ]
    }
}

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Visualiser Settings"
    isSubPage: true

    MatusStepperRow {
        first: true
        last: false
        iconName: "width"
        title: "Pill width"
        subtitle: "Width of the bar audio visualiser pill"
        value: MatusConfig.bar.widgets.audioVisualiser.pillWidth
        from: 60
        to: 300
        stepSize: 4
        suffix: "px"
        onValueModified: function (newValue) {
            MatusConfig.bar.widgets.audioVisualiser.pillWidth = newValue;
            MatusLogger.log("Set", "Visualiser pill width: " + newValue + "px");
        }
    }

    MatusStepperRow {
        first: false
        last: false
        iconName: "bar_chart"
        title: "Gain"
        subtitle: "Amplitude gain of the bar visualiser"
        value: MatusConfig.bar.widgets.audioVisualiser.pillGain
        from: 0.2
        to: 3.0
        stepSize: 0.10
        onValueModified: function (newValue) {
            MatusConfig.bar.widgets.audioVisualiser.pillGain = Math.max(0.2, Math.min(3.0, newValue));
            MatusLogger.log("Set", "Visualiser pill gain: " + newValue);
        }
    }

    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        iconName: "graphic_eq"
        title: "Click action"
        subtitle: ["Purely visual", "Toggles the media player", "Opens the dashboard music view"][MatusConfig.visualiser.clickAction === "mediaPlayer" ? 1 : MatusConfig.visualiser.clickAction === "dashboard" ? 2 : 0]

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["None", "Media Player", "Dashboard"]
                currentIndex: MatusConfig.visualiser.clickAction === "mediaPlayer" ? 1 : MatusConfig.visualiser.clickAction === "dashboard" ? 2 : 0
                onSelected: function (index) {
                    const action = index === 1 ? "mediaPlayer" : index === 2 ? "dashboard" : "none";
                    MatusConfig.visualiser.clickAction = action;
                    MatusLogger.log("Set", "Visualiser click action: " + action);
                }
            }
        ]
    }
}

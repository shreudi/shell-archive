import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Visualiser Settings"
    isSubPage: true

    MatusToggleRow {
        first: true
        last: false
        iconName: "crop_square"
        title: "Pill background"
        subtitle: "Show the rounded pill behind the bars (off: taller bare bars)"
        active: MatusConfig.visualiserPillEnabled
        checked: MatusConfig.visualiserPillEnabled
        onToggled: {
            MatusConfig.visualiserPillEnabled = !MatusConfig.visualiserPillEnabled;
            MatusLogger.log("Set", "Visualiser pill: " + MatusConfig.visualiserPillEnabled);
        }
    }

    MatusStepperRow {
        visible: MatusConfig.visualiserPillEnabled
        first: false
        last: false
        iconName: "width"
        title: "Pill width"
        subtitle: "Width of the bar audio visualiser pill"
        value: MatusConfig.visualiserPillWidth
        from: 60
        to: 300
        stepSize: 4
        suffix: "px"
        onValueModified: function (newValue) {
            MatusConfig.visualiserPillWidth = newValue;
            MatusLogger.log("Set", "Visualiser pill width: " + newValue + "px");
        }
    }

    MatusStepperRow {
        first: false
        last: false
        iconName: "bar_chart"
        title: "Gain"
        subtitle: "Amplitude gain of the bar visualiser"
        value: MatusConfig.visualiserPillGain
        from: 0.2
        to: 3.0
        stepSize: 0.10
        onValueModified: function (newValue) {
            MatusConfig.visualiserPillGain = Math.max(0.2, Math.min(3.0, newValue));
            MatusLogger.log("Set", "Visualiser pill gain: " + newValue);
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "graphic_eq"
        title: "Visualiser opens media player"
        active: MatusConfig.visualiserOpensMediaPlayer
        subtitle: MatusConfig.visualiserOpensMediaPlayer ? "Clicking the visualiser toggles the media player" : "Visualiser is purely visual"
        checked: MatusConfig.visualiserOpensMediaPlayer
        onToggled: {
            MatusConfig.visualiserOpensMediaPlayer = !MatusConfig.visualiserOpensMediaPlayer;
            MatusLogger.log("Set", "Visualiser opens media player: " + MatusConfig.visualiserOpensMediaPlayer);
        }
    }
}

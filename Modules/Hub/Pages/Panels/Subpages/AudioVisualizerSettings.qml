import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Visualizer Settings"
    isSubPage: true

    MatusToggleRow {
        first: true
        last: false
        iconName: "crop_square"
        title: "Pill background"
        subtitle: "Show the rounded pill behind the bars (off: taller bare bars)"
        active: MatusConfig.visualizerPillEnabled
        checked: MatusConfig.visualizerPillEnabled
        onToggled: {
            MatusConfig.visualizerPillEnabled = !MatusConfig.visualizerPillEnabled;
            MatusLogger.log("Set", "Visualizer pill: " + MatusConfig.visualizerPillEnabled);
        }
    }

    MatusStepperRow {
        visible: MatusConfig.visualizerPillEnabled
        first: false
        last: false
        iconName: "width"
        title: "Pill width"
        subtitle: "Width of the bar audio visualizer pill"
        value: MatusConfig.visualizerPillWidth
        from: 60
        to: 300
        stepSize: 4
        suffix: " px"
        onValueModified: function (newValue) {
            MatusConfig.visualizerPillWidth = newValue;
            MatusLogger.log("Set", "Visualizer pill width: " + newValue + "px");
        }
    }

    MatusStepperRow {
        first: false
        last: false
        iconName: "bar_chart"
        title: "Gain"
        subtitle: "Amplitude gain of the bar visualizer"
        value: MatusConfig.visualizerPillGain
        from: 0.2
        to: 3.0
        stepSize: 0.10
        onValueModified: function (newValue) {
            MatusConfig.visualizerPillGain = Math.max(0.2, Math.min(3.0, newValue));
            MatusLogger.log("Set", "Visualizer pill gain: " + newValue);
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "graphic_eq"
        title: "Visualizer opens media player"
        active: MatusConfig.visualizerOpensMediaPlayer
        subtitle: MatusConfig.visualizerOpensMediaPlayer ? "Clicking the visualizer toggles the media player" : "Visualizer is purely visual"
        checked: MatusConfig.visualizerOpensMediaPlayer
        onToggled: {
            MatusConfig.visualizerOpensMediaPlayer = !MatusConfig.visualizerOpensMediaPlayer;
            MatusLogger.log("Set", "Visualizer opens media player: " + MatusConfig.visualizerOpensMediaPlayer);
        }
    }
}

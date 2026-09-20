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
        active: MatusConfig.bar.widgets.audioVisualiser.pillEnabled
        checked: MatusConfig.bar.widgets.audioVisualiser.pillEnabled
        onToggled: {
            MatusConfig.bar.widgets.audioVisualiser.pillEnabled = !MatusConfig.bar.widgets.audioVisualiser.pillEnabled;
            MatusLogger.log("Set", "Visualiser pill: " + MatusConfig.bar.widgets.audioVisualiser.pillEnabled);
        }
    }

    MatusStepperRow {
        visible: MatusConfig.bar.widgets.audioVisualiser.pillEnabled
        first: false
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

    MatusToggleRow {
        first: false
        last: true
        iconName: "graphic_eq"
        title: "Visualiser opens media player"
        active: MatusConfig.visualiser.opensMediaPlayer
        subtitle: MatusConfig.visualiser.opensMediaPlayer ? "Clicking the visualiser toggles the media player" : "Visualiser is purely visual"
        checked: MatusConfig.visualiser.opensMediaPlayer
        onToggled: {
            MatusConfig.visualiser.opensMediaPlayer = !MatusConfig.visualiser.opensMediaPlayer;
            MatusLogger.log("Set", "Visualiser opens media player: " + MatusConfig.visualiser.opensMediaPlayer);
        }
    }
}

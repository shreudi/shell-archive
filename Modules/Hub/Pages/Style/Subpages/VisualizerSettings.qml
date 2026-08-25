import QtQuick
import Quickshell.Services.Pipewire
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // Build device model from PipeWire sinks. "auto" follows the default sink;
    // selecting a specific device captures that sink's monitor (useful to bypass
    // EasyEffects — select the EE sink to see pre-effects audio).
    readonly property var deviceModel: {
        var auto = [
            {
                text: "Auto (default)",
                value: "auto"
            }
        ];
        var nodes = Pipewire.nodes.values.filter(function (n) {
            return n.audio !== null && n.isSink === true && !n.isStream;
        });
        for (var i = 0; i < nodes.length; i++) {
            auto.push({
                text: nodes[i].description || nodes[i].name,
                value: nodes[i].name
            });
        }
        return auto;
    }

    function sourceIndex() {
        var src = MatusConfig.visualizerSource;
        for (var i = 0; i < deviceModel.length; i++) {
            if (deviceModel[i].value === src)
                return i;
        }
        return 0;
    }

    title: "Background Widget Settings"
    isSubPage: true

    HubSectionHeader {
        first: true
        text: "Audio Visualizer"
    }

    MatusConnectedToggleRow {
        first: true
        last: !MatusConfig.visualizerEnabled
        iconName: "graphic_eq"
        title: "Audio visualizer"
        subtitle: "Mountain-wave behind the desktop"
        active: MatusConfig.visualizerEnabled
        checked: MatusConfig.visualizerEnabled
        onToggled: {
            MatusConfig.visualizerEnabled = !MatusConfig.visualizerEnabled;
            MatusLogger.log("Set", "Visualizer enabled: " + MatusConfig.visualizerEnabled);
        }
    }

    MatusConnectedToggleRow {
        visible: MatusConfig.visualizerEnabled
        first: false
        last: false
        iconName: "layers_clear"
        title: "Auto-hide dock"
        subtitle: "Hide the dock while the visualizer is active"
        active: MatusConfig.visualizerAutoHideDock
        checked: MatusConfig.visualizerAutoHideDock
        onToggled: {
            MatusConfig.visualizerAutoHideDock = !MatusConfig.visualizerAutoHideDock;
            MatusLogger.log("Set", "Visualizer auto-hide dock: " + MatusConfig.visualizerAutoHideDock);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualizerEnabled
        first: false
        last: false
        interactive: false
        iconName: "speaker"
        title: "Input device"
        subtitle: "Audio source for the visualizer"
        active: true

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.deviceModel
                currentIndex: root.sourceIndex()
                onSelected: function (index) {
                    MatusConfig.visualizerSource = root.deviceModel[index].value;
                    MatusLogger.log("Set", "Visualizer source: " + root.deviceModel[index].value);
                }
            }
        ]
    }

    MatusConnectedStepperRow {
        visible: MatusConfig.visualizerEnabled
        first: false
        last: true
        title: "Frequency bars"
        subtitle: "Number of FFT bars sent by cava"
        iconName: "bar_chart"
        value: MatusConfig.visualizerBars
        from: 20
        to: 120
        // Step of 5 keeps the range endpoints and the 60 default reachable
        // (a step of 8 topped out at 116).
        stepSize: 5
        onValueModified: function (newValue) {
            MatusConfig.visualizerBars = newValue;
            MatusLogger.log("Set", "Visualizer bars: " + newValue);
        }
    }
}

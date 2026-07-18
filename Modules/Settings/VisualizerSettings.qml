import QtQuick
import Quickshell.Services.Pipewire
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders

Column {
    id: root

    // Build device model from PipeWire sinks. "auto" follows the default sink;
    // selecting a specific device captures that sink's monitor (useful to bypass
    // EasyEffects — select the EE sink to see pre-effects audio).
    readonly property var _deviceModel: {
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

    function _sourceIndex() {
        var src = MatusConfig.visualizerSource;
        for (var i = 0; i < _deviceModel.length; i++) {
            if (_deviceModel[i].value === src)
                return i;
        }
        return 0;
    }

    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Background Widgets"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
    }

    MatusSettingsRow {
        iconName: "graphic_eq"
        title: "Audio visualizer"
        subtitle: "Mountain-wave behind the desktop"
        active: MatusConfig.visualizerEnabled

        MatusToggleSwitch {
            checked: MatusConfig.visualizerEnabled
            onToggled: {
                MatusConfig.visualizerEnabled = !MatusConfig.visualizerEnabled;
                MatusLogger.log("Set", "Visualizer enabled: " + MatusConfig.visualizerEnabled);
            }
        }
    }

    MatusSettingsRow {
        visible: MatusConfig.visualizerEnabled
        iconName: "layers_clear"
        title: "Auto-hide dock"
        subtitle: "Hide the dock while the visualizer is active"
        active: MatusConfig.visualizerAutoHideDock

        MatusToggleSwitch {
            checked: MatusConfig.visualizerAutoHideDock
            onToggled: {
                MatusConfig.visualizerAutoHideDock = !MatusConfig.visualizerAutoHideDock;
                MatusLogger.log("Set", "Visualizer auto-hide dock: " + MatusConfig.visualizerAutoHideDock);
            }
        }
    }

    MatusSettingsRow {
        visible: MatusConfig.visualizerEnabled
        active: true
        iconName: "speaker"
        title: "Input device"
        subtitle: "Audio source for the visualizer"

        MatusSplitButton {
            mode: MatusSplitButton.Mode.TextOnly
            model: root._deviceModel
            currentIndex: root._sourceIndex()
            onSelected: function (index) {
                MatusConfig.visualizerSource = root._deviceModel[index].value;
                MatusLogger.log("Set", "Visualizer source: " + root._deviceModel[index].value);
            }
        }
    }

    MatusSliderRow {
        id: visualizerBarsSlider

        width: parent.width
        visible: MatusConfig.visualizerEnabled
        title: "Frequency bars"
        subtitle: "Number of FFT bars sent by cava"
        iconName: "bar_chart"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: MatusConfig.visualizerBars
        minValue: 20
        maxValue: 120
        defaultValue: MatusConfig.defaults.visualizerBars
        onSliderValueChanged: function (newValue) {
            MatusConfig.visualizerBars = newValue;
            MatusLogger.log("Set", "Visualizer bars: " + newValue);
        }

        onResetClicked: {
            MatusConfig.visualizerBars = MatusConfig.defaults.visualizerBars;
            visualizerBarsSlider.value = Qt.binding(function () {
                return MatusConfig.visualizerBars;
            });
            MatusLogger.log("Set", "Visualizer bars reset to " + MatusConfig.defaults.visualizerBars);
        }
    }
}

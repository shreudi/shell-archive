import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders

Column {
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
        onSliderValueChanged: function(newValue) {
            MatusConfig.visualizerBars = newValue;
            MatusLogger.log("Set", "Visualizer bars: " + newValue);
        }

        onResetClicked: {
            MatusConfig.visualizerBars = MatusConfig.defaults.visualizerBars;
            visualizerBarsSlider.value = Qt.binding(function() {
                return MatusConfig.visualizerBars;
            });
            MatusLogger.log("Set", "Visualizer bars reset to " + MatusConfig.defaults.visualizerBars);
        }
    }
}

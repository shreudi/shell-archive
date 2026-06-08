import QtQuick
import qs.Core
import qs.Components

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Launcher"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }

    MatusSliderRow {
        id: huggingSlider

        width: parent.width
        title: "Hugging strength"
        subtitle: "How much the launcher shape hugs the screen edge"
        iconName: "line_curve"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.launcherHuggingStrength
        minValue: 0
        maxValue: 120
        unit: " %"
        defaultValue: MatusConfig.defaults.launcherHuggingStrength
        onSliderValueChanged: function(newValue) {
            MatusConfig.launcherHuggingStrength = newValue;
            MatusLogger.log("Set", "Launcher hugging strength: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.launcherHuggingStrength = MatusConfig.defaults.launcherHuggingStrength;
            huggingSlider.value = Qt.binding(function() {
                return MatusConfig.launcherHuggingStrength;
            });
            MatusLogger.log("Set", "Launcher hugging strength reset to " + MatusConfig.defaults.launcherHuggingStrength + "%");
        }
    }
}

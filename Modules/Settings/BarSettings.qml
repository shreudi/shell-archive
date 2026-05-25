import QtQuick
import qs.Components
import qs.Core

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Bar"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true
    }

    MatusSettingsRow {
        iconName: "crop_square"
        title: "Bar shape"
        subtitle: MatusConfig.barMode === "hugging" ? "Hugging screen edges" : "Flat with adjustable width"

        MatusSegmentedButton {
            model: ["Flat", "Hugging"]
            currentIndex: MatusConfig.barMode === "hugging" ? 1 : 0
            onSelected: function(index) {
                const mode = index === 0 ? "flat" : "hugging";
                MatusConfig.barMode = mode;
                MatusLogger.log("Set", "Bar mode: " + mode);
            }
        }

    }

    MatusSliderRow {
        id: barWidthSlider

        width: parent.width
        visible: MatusConfig.barMode === "flat"
        title: "Bar width"
        subtitle: "Percentage of screen width"
        iconName: "unfold_less"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: MatusConfig.barWidth
        minValue: 50
        maxValue: 100
        unit: "%"
        defaultValue: MatusConfig.defaults.barWidth
        onSliderValueChanged: function(newValue) {
            MatusConfig.barWidth = newValue;
            MatusLogger.log("Set", "Bar width: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.barWidth = MatusConfig.defaults.barWidth;
            barWidthSlider.value = Qt.binding(function() {
                return MatusConfig.barWidth;
            });
            MatusLogger.log("Set", "Bar width reset to " + MatusConfig.defaults.barWidth + "%");
        }
    }

    MatusSliderRow {
        id: huggingSlider

        width: parent.width
        visible: MatusConfig.barMode === "hugging"
        title: "Corner rounding"
        subtitle: "Rounding size of the bar corner curves"
        iconName: "line_curve"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: MatusConfig.barHuggingStrength
        minValue: 0
        maxValue: 120
        unit: " %"
        defaultValue: MatusConfig.defaults.barHuggingStrength
        onSliderValueChanged: function(newValue) {
            MatusConfig.barHuggingStrength = newValue;
            MatusLogger.log("Set", "Bar hugging strength: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.barHuggingStrength = MatusConfig.defaults.barHuggingStrength;
            huggingSlider.value = Qt.binding(function() {
                return MatusConfig.barHuggingStrength;
            });
            MatusLogger.log("Set", "Bar hugging strength reset to " + MatusConfig.defaults.barHuggingStrength + "%");
        }
    }

}

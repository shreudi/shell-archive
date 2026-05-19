import QtQuick
import qs.Components
import qs.Core

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Appearance"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true
    }

    MatusSliderRow {
        id: fontScaleSlider

        width: parent.width
        title: "Font size"
        subtitle: "Scale all text sizes"
        iconName: "text_fields"
        sliderVariant: MatusSlider.Variant.XXS
        rowHeightOverride: Theming.rowHeightSettingsSliderTall
        value: MatusConfig.fontScale
        minValue: 0
        maxValue: 10
        unit: ""
        defaultValue: MatusConfig.defaults.fontScale
        onSliderValueChanged: function(newValue) {
            MatusConfig.fontScale = newValue;
            MatusLogger.log("Set", "Font scale: " + newValue);
        }
        onResetClicked: {
            MatusConfig.fontScale = MatusConfig.defaults.fontScale;
            fontScaleSlider.value = Qt.binding(function() {
                return MatusConfig.fontScale;
            });
            MatusLogger.log("Set", "Font scale reset to " + MatusConfig.fontScale);
        }
    }

    MatusSliderRow {
        id: paddingScaleSlider

        width: parent.width
        title: "Padding"
        subtitle: "Scale component sizes and heights"
        iconName: "padding"
        sliderVariant: MatusSlider.Variant.XXS
        rowHeightOverride: Theming.rowHeightSettingsSliderTall
        value: MatusConfig.paddingScale
        minValue: 0
        maxValue: 10
        unit: ""
        defaultValue: MatusConfig.defaults.paddingScale
        onSliderValueChanged: function(newValue) {
            MatusConfig.paddingScale = newValue;
            MatusLogger.log("Set", "Padding scale: " + newValue);
        }
        onResetClicked: {
            MatusConfig.paddingScale = MatusConfig.defaults.paddingScale;
            paddingScaleSlider.value = Qt.binding(function() {
                return MatusConfig.paddingScale;
            });
            MatusLogger.log("Set", "Padding scale reset to " + MatusConfig.paddingScale);
        }
    }

    MatusSliderRow {
        id: spacingScaleSlider

        width: parent.width
        title: "Spacing"
        subtitle: "Scale gaps and margins"
        iconName: "aspect_ratio"
        sliderVariant: MatusSlider.Variant.XXS
        rowHeightOverride: Theming.rowHeightSettingsSliderTall
        value: MatusConfig.spacingScale
        minValue: 0
        maxValue: 10
        unit: ""
        defaultValue: MatusConfig.defaults.spacingScale
        onSliderValueChanged: function(newValue) {
            MatusConfig.spacingScale = newValue;
            MatusLogger.log("Set", "Spacing scale: " + newValue);
        }
        onResetClicked: {
            MatusConfig.spacingScale = MatusConfig.defaults.spacingScale;
            spacingScaleSlider.value = Qt.binding(function() {
                return MatusConfig.spacingScale;
            });
            MatusLogger.log("Set", "Spacing scale reset to " + MatusConfig.spacingScale);
        }
    }

    MatusSliderRow {
        id: radiusScaleSlider

        width: parent.width
        title: "Corner roundness"
        subtitle: "Scale border radius (0 = sharp)"
        iconName: "rounded_corner"
        sliderVariant: MatusSlider.Variant.XXS
        rowHeightOverride: Theming.rowHeightSettingsSliderTall
        value: MatusConfig.radiusScale
        minValue: 0
        maxValue: 10
        unit: ""
        defaultValue: MatusConfig.defaults.radiusScale
        onSliderValueChanged: function(newValue) {
            MatusConfig.radiusScale = newValue;
            MatusLogger.log("Set", "Radius scale: " + newValue);
        }
        onResetClicked: {
            MatusConfig.radiusScale = MatusConfig.defaults.radiusScale;
            radiusScaleSlider.value = Qt.binding(function() {
                return MatusConfig.radiusScale;
            });
            MatusLogger.log("Set", "Radius scale reset to " + MatusConfig.radiusScale);
        }
    }

}

import QtQuick
import qs.Components
import qs.Core

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Animations"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true
    }

    MatusSettingsRow {
        iconName: "animation"
        title: "Expressive motion"
        subtitle: "Bouncy spatial curves with overshoot settle"
        active: MatusConfig.animOvershootEnabled

        MatusToggleSwitch {
            checked: MatusConfig.animOvershootEnabled
            onToggled: {
                MatusConfig.animOvershootEnabled = !MatusConfig.animOvershootEnabled;
                MatusLogger.log("Set", "Expressive motion: " + MatusConfig.animOvershootEnabled);
            }
        }

    }

    MatusSliderRow {
        id: strengthSlider

        width: parent.width
        visible: MatusConfig.animOvershootEnabled
        title: "Overshoot strength"
        subtitle: "How bouncy the expressive motion feels"
        iconName: "motion_blur"
        sliderVariant: MatusSlider.Variant.XXS
        rowHeightOverride: Theming.rowHeightSettingsSliderTall
        value: MatusConfig.animOvershootStrength
        minValue: 0
        maxValue: 200
        unit: " %"
        defaultValue: MatusConfig.defaults.animOvershootStrength
        onSliderValueChanged: function(newValue) {
            MatusConfig.animOvershootStrength = newValue;
            MatusLogger.log("Set", "Overshoot strength: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.animOvershootStrength = MatusConfig.defaults.animOvershootStrength;
            strengthSlider.value = Qt.binding(function() {
                return MatusConfig.animOvershootStrength;
            });
            MatusLogger.log("Set", "Overshoot strength reset to " + MatusConfig.defaults.animOvershootStrength + "%");
        }
    }

    MatusSliderRow {
        id: durationSlider

        width: parent.width
        title: "Duration scale"
        subtitle: "Lower is faster animation, higher is slower animation"
        iconName: "speed"
        sliderVariant: MatusSlider.Variant.XXS
        rowHeightOverride: Theming.rowHeightSettingsSliderTall
        value: MatusConfig.animSpeedScale
        minValue: 50
        maxValue: 200
        unit: " %"
        defaultValue: MatusConfig.defaults.animSpeedScale
        onSliderValueChanged: function(newValue) {
            MatusConfig.animSpeedScale = newValue;
            MatusLogger.log("Set", "Duration scale: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.animSpeedScale = MatusConfig.defaults.animSpeedScale;
            durationSlider.value = Qt.binding(function() {
                return MatusConfig.animSpeedScale;
            });
            MatusLogger.log("Set", "Duration scale reset to " + MatusConfig.defaults.animSpeedScale + "%");
        }
    }

}

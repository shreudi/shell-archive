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
        title: "Bouncy overshoot"
        subtitle: "Material 3 expressive spatial curves"
        active: MatusConfig.animOvershootEnabled
        onClicked: {
            MatusConfig.animOvershootEnabled = !MatusConfig.animOvershootEnabled;
            MatusLogger.log("Set", "Animation overshoot: " + MatusConfig.animOvershootEnabled);
        }

        MatusToggleSwitch {
            checked: MatusConfig.animOvershootEnabled
            onToggled: {
                MatusConfig.animOvershootEnabled = !MatusConfig.animOvershootEnabled;
                MatusLogger.log("Set", "Animation overshoot: " + MatusConfig.animOvershootEnabled);
            }
        }

    }

    MatusSliderRow {
        id: durationSlider

        width: parent.width
        title: "Duration scale"
        subtitle: "Lower is faster, higher is slower"
        iconName: "speed"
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
            MatusLogger.log("Set", "Duration scale reset to " + MatusConfig.animSpeedScale + "%");
        }
    }

}

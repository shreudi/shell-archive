import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders

Column {
    id: root

    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Night Light"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }

    MatusSettingsRow {
        iconName: "bedtime_off"
        iconActiveName: "bedtime"
        title: "Night Light"
        subtitle: MatusNightLightService.available ? (MatusNightLightService.nightLightEnabled ? MatusNightLightService.currentTemp + "K" : "Disabled") : "Hyprsunset not found"
        active: MatusNightLightService.nightLightEnabled

        MatusToggleSwitch {
            checked: MatusNightLightService.nightLightEnabled
            onToggled: MatusNightLightService.toggle()
        }
    }

    MatusSettingsRow {
        visible: MatusNightLightService.nightLightEnabled && MatusNightLightService.currentMode === "day"
        iconName: "bedtime"
        title: "Enable Now"
        subtitle: MatusNightLightService.scheduleOverride ? "Returns at next scheduled night" : "Apply night temperature now"
        active: MatusNightLightService.scheduleOverride

        MatusToggleSwitch {
            checked: MatusNightLightService.scheduleOverride
            onToggled: MatusNightLightService.scheduleOverride ? MatusNightLightService.clearOverride() : MatusNightLightService.enableNow()
        }
    }

    MatusSliderRow {
        id: nightTempSlider

        width: parent.width
        mode: MatusSliderRow.Mode.Title
        title: "Night Temperature"
        iconName: "bedtime"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.nightLightNightTemp
        minValue: 2500
        maxValue: 6500
        sliderEnabled: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        active: MatusNightLightService.nightLightEnabled
        unit: "K"
        defaultValue: MatusConfig.defaults.nightLightNightTemp
        updateOnRelease: true
        onSliderValueChanged: function(v) {
            MatusConfig.nightLightNightTemp = v;
            MatusNightLightService.applySettings();
        }
        onResetClicked: {
            MatusConfig.nightLightNightTemp = MatusConfig.defaults.nightLightNightTemp;
            nightTempSlider.value = Qt.binding(function() {
                return MatusConfig.nightLightNightTemp;
            });
            MatusNightLightService.applySettings();
            MatusLogger.log("Set", "Reset night temperature to " + MatusConfig.defaults.nightLightNightTemp + "K");
        }
    }

    MatusSliderRow {
        id: dayTempSlider

        width: parent.width
        mode: MatusSliderRow.Mode.Title
        title: "Day Temperature"
        iconName: "light_mode"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.nightLightDayTemp
        minValue: 2500
        maxValue: 6500
        sliderEnabled: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        active: MatusNightLightService.nightLightEnabled
        unit: "K"
        defaultValue: MatusConfig.defaults.nightLightDayTemp
        updateOnRelease: true
        onSliderValueChanged: function(v) {
            MatusConfig.nightLightDayTemp = v;
            MatusNightLightService.applySettings();
        }
        onResetClicked: {
            MatusConfig.nightLightDayTemp = MatusConfig.defaults.nightLightDayTemp;
            dayTempSlider.value = Qt.binding(function() {
                return MatusConfig.nightLightDayTemp;
            });
            MatusNightLightService.applySettings();
            MatusLogger.log("Set", "Reset day temperature to " + MatusConfig.defaults.nightLightDayTemp + "K");
        }
    }

    MatusTextInputRow {
        title: "Night Starts At"
        showIconCircle: false
        enabled: MatusNightLightService.nightLightEnabled
        opacity: MatusNightLightService.nightLightEnabled ? 1 : Theming.opacityDisabled
        inputText: MatusConfig.nightLightNightTime
        inputEnabled: MatusNightLightService.nightLightEnabled
        isModified: MatusConfig.nightLightNightTime !== MatusConfig.defaults.nightLightNightTime
        onTextSubmitted: function(text) {
            MatusConfig.nightLightNightTime = text;
            MatusNightLightService.applySettings();
        }
        onResetClicked: {
            MatusConfig.nightLightNightTime = MatusConfig.defaults.nightLightNightTime;
            MatusNightLightService.applySettings();
            MatusLogger.log("Set", "Reset night time to " + MatusConfig.defaults.nightLightNightTime);
        }

        inputValidator: RegularExpressionValidator {
            regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
        }
    }

    MatusTextInputRow {
        title: "Day Starts At"
        showIconCircle: false
        enabled: MatusNightLightService.nightLightEnabled
        opacity: MatusNightLightService.nightLightEnabled ? 1 : Theming.opacityDisabled
        inputText: MatusConfig.nightLightDayTime
        inputEnabled: MatusNightLightService.nightLightEnabled
        isModified: MatusConfig.nightLightDayTime !== MatusConfig.defaults.nightLightDayTime
        onTextSubmitted: function(text) {
            MatusConfig.nightLightDayTime = text;
            MatusNightLightService.applySettings();
        }
        onResetClicked: {
            MatusConfig.nightLightDayTime = MatusConfig.defaults.nightLightDayTime;
            MatusNightLightService.applySettings();
            MatusLogger.log("Set", "Reset day time to " + MatusConfig.defaults.nightLightDayTime);
        }

        inputValidator: RegularExpressionValidator {
            regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
        }
    }
}

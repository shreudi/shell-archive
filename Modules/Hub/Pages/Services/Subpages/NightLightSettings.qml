import QtQuick
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Night Light Settings"
    isSubPage: true

    MatusToggleRow {
        first: true
        last: false
        iconName: "bedtime_off"
        iconActiveName: "bedtime"
        title: "Night Light"
        subtitle: MatusNightLightService.available ? (MatusNightLightService.nightLightEnabled ? MatusNightLightService.currentTemp + "K" : "Disabled") : "Hyprsunset not found"
        active: MatusNightLightService.nightLightEnabled
        checked: MatusNightLightService.nightLightEnabled
        onToggled: MatusNightLightService.toggle()
    }

    MatusToggleRow {
        visible: MatusNightLightService.nightLightEnabled && MatusNightLightService.currentMode === "day"
        first: false
        last: false
        iconName: "bedtime"
        title: "Enable Now"
        subtitle: MatusNightLightService.scheduleOverride ? "Returns at next scheduled night" : "Apply night temperature now"
        active: MatusNightLightService.scheduleOverride
        checked: MatusNightLightService.scheduleOverride
        onToggled: MatusNightLightService.scheduleOverride ? MatusNightLightService.clearOverride() : MatusNightLightService.enableNow()
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Night Temperature"
        iconName: "bedtime"
        value: MatusConfig.services.nightLight.nightTemp
        from: 2500
        to: 6500
        stepSize: 100
        suffix: "K"
        enabled: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        active: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        onValueModified: function (v) {
            MatusConfig.services.nightLight.nightTemp = v;
            MatusNightLightService.applySettings();
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Day Temperature"
        iconName: "light_mode"
        value: MatusConfig.services.nightLight.dayTemp
        from: 2500
        to: 6500
        stepSize: 100
        suffix: "K"
        enabled: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        active: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        onValueModified: function (v) {
            MatusConfig.services.nightLight.dayTemp = v;
            MatusNightLightService.applySettings();
        }
    }

    MatusTextInputRow {
        first: false
        last: false
        connected: true
        title: "Night Starts At"
        showIconCircle: false
        enabled: MatusNightLightService.nightLightEnabled
        inputText: MatusConfig.services.nightLight.nightTime
        inputEnabled: MatusNightLightService.nightLightEnabled
        isModified: MatusConfig.services.nightLight.nightTime !== "18:00"
        onTextSubmitted: function (text) {
            MatusConfig.services.nightLight.nightTime = text;
            MatusNightLightService.applySettings();
        }
        onResetClicked: {
            MatusConfig.services.nightLight.nightTime = "18:00";
            MatusNightLightService.applySettings();
            MatusLogger.log("Set", "Reset night time to 18:00");
        }

        inputValidator: RegularExpressionValidator {
            regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
        }
    }

    MatusTextInputRow {
        first: false
        last: true
        title: "Day Starts At"
        showIconCircle: false
        enabled: MatusNightLightService.nightLightEnabled
        inputText: MatusConfig.services.nightLight.dayTime
        inputEnabled: MatusNightLightService.nightLightEnabled
        isModified: MatusConfig.services.nightLight.dayTime !== "06:00"
        onTextSubmitted: function (text) {
            MatusConfig.services.nightLight.dayTime = text;
            MatusNightLightService.applySettings();
        }
        onResetClicked: {
            MatusConfig.services.nightLight.dayTime = "06:00";
            MatusNightLightService.applySettings();
            MatusLogger.log("Set", "Reset day time to 06:00");
        }

        inputValidator: RegularExpressionValidator {
            regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
        }
    }
}

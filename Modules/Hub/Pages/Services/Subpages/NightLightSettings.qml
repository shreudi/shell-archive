import QtQuick
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Night Light Settings"
    isSubPage: true

    MatusConnectedToggleRow {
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

    MatusConnectedToggleRow {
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

    MatusConnectedStepperRow {
        first: false
        last: false
        title: "Night Temperature"
        iconName: "bedtime"
        value: MatusConfig.nightLightNightTemp
        from: 2500
        to: 6500
        stepSize: 100
        suffix: "K"
        enabled: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        active: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        onValueModified: function (v) {
            MatusConfig.nightLightNightTemp = v;
            MatusNightLightService.applySettings();
        }
    }

    MatusConnectedStepperRow {
        first: false
        last: false
        title: "Day Temperature"
        iconName: "light_mode"
        value: MatusConfig.nightLightDayTemp
        from: 2500
        to: 6500
        stepSize: 100
        suffix: "K"
        enabled: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        active: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        onValueModified: function (v) {
            MatusConfig.nightLightDayTemp = v;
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
        inputText: MatusConfig.nightLightNightTime
        inputEnabled: MatusNightLightService.nightLightEnabled
        isModified: MatusConfig.nightLightNightTime !== MatusConfig.defaults.nightLightNightTime
        onTextSubmitted: function (text) {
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
        first: false
        last: true
        title: "Day Starts At"
        showIconCircle: false
        enabled: MatusNightLightService.nightLightEnabled
        inputText: MatusConfig.nightLightDayTime
        inputEnabled: MatusNightLightService.nightLightEnabled
        isModified: MatusConfig.nightLightDayTime !== MatusConfig.defaults.nightLightDayTime
        onTextSubmitted: function (text) {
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

pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Night Light Settings"
    isSubPage: true

    // Released when the Hub window is destroyed.
    MatusServiceRef {
        service: MatusNightLightService
    }

    // Status
    HubSectionHeader {
        first: true
        text: "Status"
    }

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
        first: false
        last: true
        iconName: "bedtime"
        title: "Enable Now"
        subtitle: MatusNightLightService.scheduleOverride ? "Returns at next scheduled night" : "Apply night temperature now"
        active: MatusNightLightService.scheduleOverride
        checked: MatusNightLightService.scheduleOverride
        onToggled: MatusNightLightService.scheduleOverride ? MatusNightLightService.clearOverride() : MatusNightLightService.enableNow()
    }

    // Temperature
    HubSectionHeader {
        text: "Temperature"
    }

    MatusStepperRow {
        first: true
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
            MatusConfig.services.nightLight.nightTemp = v
            MatusNightLightService.applySettings()
        }
    }

    MatusStepperRow {
        first: false
        last: true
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
            MatusConfig.services.nightLight.dayTemp = v
            MatusNightLightService.applySettings()
        }
    }

    // Schedule
    HubSectionHeader {
        text: "Schedule"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "wb_twilight"
        title: "Automatic Schedule"
        subtitle: MatusConfig.services.nightLight.autoSchedule ? "Sunset & sunrise from weather" : "Manual times below"
        active: MatusConfig.services.nightLight.autoSchedule
        checked: MatusConfig.services.nightLight.autoSchedule
        onToggled: {
            MatusConfig.services.nightLight.autoSchedule = !MatusConfig.services.nightLight.autoSchedule
            MatusNightLightService.applySettings()
        }
    }

    // Auto mode: read-only info rows showing the live weather times
    MatusConnectedRow {
        visible: MatusConfig.services.nightLight.autoSchedule
        active: true
        first: false
        last: false
        interactive: false
        title: "Night Starts At"
        subtitle: "Sunset · " + (MatusWeatherService.sunset || "--:--")
        iconName: "bedtime"
    }

    MatusConnectedRow {
        visible: MatusConfig.services.nightLight.autoSchedule
        active: true
        first: false
        last: true
        interactive: false
        title: "Day Starts At"
        subtitle: "Sunrise · " + (MatusWeatherService.sunrise || "--:--")
        iconName: "light_mode"
    }

    MatusTextInputRow {
        visible: !MatusConfig.services.nightLight.autoSchedule
        active: isModified
        first: false
        last: false
        title: "Night Starts At"
        iconName: "bedtime"
        enabled: MatusNightLightService.nightLightEnabled
        inputText: MatusConfig.services.nightLight.nightTime
        placeholderText: "HH:MM"
        inputEnabled: MatusNightLightService.nightLightEnabled
        isModified: MatusConfig.services.nightLight.nightTime !== "18:00"
        onTextSubmitted: function (text) {
            MatusConfig.services.nightLight.nightTime = text
            MatusNightLightService.applySettings()
        }
        onResetClicked: {
            MatusConfig.services.nightLight.nightTime = "18:00"
            MatusNightLightService.applySettings()
            MatusLogger.log("Set", "Reset night time to 18:00")
        }

        inputValidator: RegularExpressionValidator {
            regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
        }
    }

    MatusTextInputRow {
        visible: !MatusConfig.services.nightLight.autoSchedule
        active: isModified
        first: false
        last: true
        title: "Day Starts At"
        iconName: "light_mode"
        enabled: MatusNightLightService.nightLightEnabled
        inputText: MatusConfig.services.nightLight.dayTime
        placeholderText: "HH:MM"
        inputEnabled: MatusNightLightService.nightLightEnabled
        isModified: MatusConfig.services.nightLight.dayTime !== "06:00"
        onTextSubmitted: function (text) {
            MatusConfig.services.nightLight.dayTime = text
            MatusNightLightService.applySettings()
        }
        onResetClicked: {
            MatusConfig.services.nightLight.dayTime = "06:00"
            MatusNightLightService.applySettings()
            MatusLogger.log("Set", "Reset day time to 06:00")
        }

        inputValidator: RegularExpressionValidator {
            regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
        }
    }
}

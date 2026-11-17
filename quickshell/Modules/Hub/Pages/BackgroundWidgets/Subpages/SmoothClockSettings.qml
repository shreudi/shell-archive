pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Bindings ---
    title: "Smooth Clock Settings"
    isSubPage: true

    // --- Rows ---
    HubSectionHeader {
        first: true
        text: "Smooth Clock"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.clock.smooth.enabled
        iconName: "schedule"
        title: "Smooth clock"
        subtitle: "Lockscreen-style digital clock layout"
        active: MatusConfig.backgroundWidgets.clock.smooth.enabled
        checked: MatusConfig.backgroundWidgets.clock.smooth.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.clock.smooth.enabled = !MatusConfig.backgroundWidgets.clock.smooth.enabled
            MatusLogger.log("Set", "Smooth clock enabled: " + MatusConfig.backgroundWidgets.clock.smooth.enabled)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.smooth.enabled
        first: false
        last: false
        iconName: "calendar_today"
        title: "Date & weather"
        subtitle: "Show date and live weather information alongside time"
        active: MatusConfig.backgroundWidgets.clock.smooth.showDateAndWeather
        checked: MatusConfig.backgroundWidgets.clock.smooth.showDateAndWeather
        onToggled: {
            MatusConfig.backgroundWidgets.clock.smooth.showDateAndWeather = !MatusConfig.backgroundWidgets.clock.smooth.showDateAndWeather
            MatusLogger.log("Set", "Smooth clock date & weather: " + MatusConfig.backgroundWidgets.clock.smooth.showDateAndWeather)
        }
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.clock.smooth.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.clock.smooth.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.clock.smooth.scale = newValue / 100
            MatusLogger.log("Set", "Smooth clock scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.clock.smooth.scale = 1.0
            MatusLogger.log("Set", "Smooth clock scale reset to 100%")
        }
    }
}

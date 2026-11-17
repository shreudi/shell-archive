pragma ComponentBehavior: Bound

import "../Components"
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

    WidgetScaleSliderRow {
        visible: MatusConfig.backgroundWidgets.clock.smooth.enabled
        first: false
        last: true
        scaleValue: MatusConfig.backgroundWidgets.clock.smooth.scale ?? 1.0
        onScaleCommitted: function (newScale) {
            MatusConfig.backgroundWidgets.clock.smooth.scale = newScale
            MatusLogger.log("Set", "Smooth clock scale: " + Math.round(newScale * 100) + "%")
        }
    }
}

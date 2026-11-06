import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

Column {
    Layout.fillWidth: true
    spacing: 0

    HubSectionHeader {
        first: false
        text: "Weather"
    }

    MatusTextInputRow {
        first: true
        last: true
        iconName: "location_on"
        title: "Weather location"
        subtitle: "Leave empty to auto-detect, or enter a city name"
        active: isModified
        inputWidth: 140
        inputText: MatusConfig.services.weather.location
        commitOnFocusLoss: true
        isModified: MatusConfig.services.weather.location !== ""
        onTextSubmitted: function (text) {
            MatusConfig.services.weather.location = text
            MatusWeatherService.fetchWeather()
            MatusLogger.log("Set", "Weather location: " + MatusConfig.services.weather.location)
        }
        onResetClicked: {
            MatusConfig.services.weather.location = ""
            MatusWeatherService.fetchWeather()
            MatusLogger.log("Set", "Reset weather location")
        }
    }
}

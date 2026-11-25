import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

ColumnLayout {
    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    HubSectionHeader {
        first: false
        text: "Weather"
    }

    MatusTextInputRow {
        first: true
        last: false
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

    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        iconName: "thermostat"
        title: "Temperature units"
        subtitle: "Convert all weather temperatures"
        active: true

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Celsius", "Fahrenheit"]
                currentIndex: MatusConfig.services.weather.unit === "fahrenheit" ? 1 : 0
                onSelected: function (index) {
                    const unit = index === 1 ? "fahrenheit" : "celsius"
                    MatusConfig.services.weather.unit = unit
                    MatusLogger.log("Set", "Weather temperature units: " + unit)
                }
            }
        ]
    }
}

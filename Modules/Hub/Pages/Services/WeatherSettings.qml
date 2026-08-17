import QtQuick
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

Column {
    width: parent.width
    spacing: 0

    HubSectionHeader {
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
        inputText: MatusConfig.weatherLocation
        commitOnFocusLoss: true
        isModified: MatusConfig.weatherLocation !== MatusConfig.defaults.weatherLocation
        onTextSubmitted: function (text) {
            MatusConfig.weatherLocation = text;
            MatusWeatherService.fetchWeather();
            MatusLogger.log("Set", "Weather location: " + MatusConfig.weatherLocation);
        }
        onResetClicked: {
            MatusConfig.weatherLocation = MatusConfig.defaults.weatherLocation;
            MatusWeatherService.fetchWeather();
            MatusLogger.log("Set", "Reset weather location");
        }
    }
}

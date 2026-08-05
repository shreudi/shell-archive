import QtQuick
import qs.Core
import qs.Services
import qs.Components.Rows

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Weather"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
    }

    MatusTextInputRow {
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
            MatusWeatherService._fetchWeather();
            MatusLogger.log("Set", "Weather location: " + MatusConfig.weatherLocation);
        }
        onResetClicked: {
            MatusConfig.weatherLocation = MatusConfig.defaults.weatherLocation;
            MatusWeatherService._fetchWeather();
            MatusLogger.log("Set", "Reset weather location");
        }
    }
}

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "Weather"
    isSubPage: true

    MatusTextInputRow {
        first: true
        last: false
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

    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        iconName: "swap_horiz"
        title: "Icon side"
        active: true
        subtitle: MatusConfig.weatherIconSide === "right" ? "Icon on the right of the temperature" : "Icon on the left of the temperature"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Left", "Right"]
                currentIndex: MatusConfig.weatherIconSide === "right" ? 1 : 0
                onSelected: function (index) {
                    const side = index === 1 ? "right" : "left";
                    MatusConfig.weatherIconSide = side;
                    MatusLogger.log("Set", "Weather icon side: " + side);
                }
            }
        ]
    }
}

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Weather"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }

    MatusSettingsRow {
        iconName: "location_on"
        title: "Weather location"
        subtitle: "Leave empty to auto-detect, or enter a city name"

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: false
            implicitWidth: 140
            height: Theming.rowHeightSlim
            radius: Theming.radiusSm
            color: Theming.surfaceContainerHighest
            // Outline borders not needed — spacious layout provides clear input boundary
            border.color: Theming.primary
            border.width: locationInput.activeFocus ? 2 : 0

            TextInput {
                id: locationInput

                anchors.fill: parent
                anchors.leftMargin: Theming.spacingMd
                anchors.rightMargin: Theming.spacingMd
                anchors.verticalCenter: parent.verticalCenter
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: Theming.fontWeightDemiBold
                verticalAlignment: Text.AlignVCenter
                clip: true
                text: MatusConfig.weatherLocation
                onAccepted: {
                    MatusConfig.weatherLocation = text.trim();
                    MatusWeatherService._fetchWeather();
                    MatusLogger.log("Set", "Weather location: " + MatusConfig.weatherLocation);
                }
                onActiveFocusChanged: {
                    if (!activeFocus && text !== MatusConfig.weatherLocation) {
                        MatusConfig.weatherLocation = text.trim();
                        MatusWeatherService._fetchWeather();
                        MatusLogger.log("Set", "Weather location: " + MatusConfig.weatherLocation);
                    }
                }
                Keys.onReturnPressed: {
                    MatusConfig.weatherLocation = text.trim();
                    MatusWeatherService._fetchWeather();
                    locationInput.focus = false;
                    MatusLogger.log("Set", "Weather location: " + MatusConfig.weatherLocation);
                }
                Keys.onEnterPressed: {
                    MatusConfig.weatherLocation = text.trim();
                    MatusWeatherService._fetchWeather();
                    locationInput.focus = false;
                    MatusLogger.log("Set", "Weather location: " + MatusConfig.weatherLocation);
                }
            }
        }

        MatusResetButton {
            Layout.alignment: Qt.AlignVCenter
            isModified: MatusConfig.weatherLocation !== MatusConfig.defaults.weatherLocation
            onClicked: {
                MatusConfig.weatherLocation = MatusConfig.defaults.weatherLocation;
                locationInput.text = Qt.binding(function() {
                    return MatusConfig.weatherLocation;
                });
                MatusWeatherService._fetchWeather();
                MatusLogger.log("Set", "Reset weather location");
            }
        }
    }
}

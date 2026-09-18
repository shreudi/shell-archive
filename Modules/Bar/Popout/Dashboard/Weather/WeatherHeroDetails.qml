pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations

// Hero right column: condition description plus detail metrics (feels like,
// high/low, precipitation, humidity, clouds, wind). Row heights and spacing
// match WeatherHeroDaily's grid so the seven lines pair up across the card.
ColumnLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Functions ---
    // Reset every element to its pre-entrance state — the warm loader keeps
    // this content alive between opens, so each open must restart cleanly
    function resetEntrance() {
        condAnim.reset();
        feelsAnim.reset();
        highLowAnim.reset();
        precipAnim.reset();
        humidityAnim.reset();
        cloudsAnim.reset();
        windAnim.reset();
    }

    function startEntrance() {
        condAnim.start();
        feelsAnim.start();
        highLowAnim.start();
        precipAnim.start();
        humidityAnim.start();
        cloudsAnim.start();
        windAnim.start();
    }

    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    // Safety net in case construction happens while already open (initial
    // binding evaluation may not deliver the isOpen edge to the handler above)
    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

    spacing: Theming.spacing

    // Condition
    Text {
        id: condText

        Layout.preferredHeight: Theming.iconSizeMd
        verticalAlignment: Text.AlignVCenter

        text: (MatusWeatherService.description || "").toLowerCase()
        color: Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeLarger
        font.variableAxes: Theming.fontAxesMedium
        opacity: 0.0

        transform: Translate {
            id: condTranslate

            x: Math.round(16 * Theming.paddingMultiplier)
        }

        SlideAnim {
            id: condAnim

            target: condText
            slide: condTranslate
            offset: Math.round(16 * Theming.paddingMultiplier)
            delayBase: 160
        }
    }

    // Feels like
    Text {
        id: feelsText

        Layout.preferredHeight: Theming.iconSizeMd
        verticalAlignment: Text.AlignVCenter

        text: "Feels like " + (MatusWeatherService.feelsLike !== "" ? MatusWeatherService.feelsLike : "--")
        color: Theming.withAlpha(Theming.surfaceOn, 0.95)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesMedium
        opacity: 0.0

        transform: Translate {
            id: feelsTranslate

            x: Math.round(16 * Theming.paddingMultiplier)
        }

        SlideAnim {
            id: feelsAnim

            target: feelsText
            slide: feelsTranslate
            offset: Math.round(16 * Theming.paddingMultiplier)
            delayBase: 180
        }
    }

    // High / Low
    Text {
        id: highLowText

        Layout.preferredHeight: Theming.iconSizeMd
        verticalAlignment: Text.AlignVCenter

        text: {
            const forecast = MatusWeatherService.dailyForecast;
            if (!forecast || forecast.length === 0)
                return "High: -- | Low: --";
            return "High: " + forecast[0].high + " | Low: " + forecast[0].low;
        }
        color: Theming.withAlpha(Theming.surfaceOn, 0.85)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesMedium
        opacity: 0.0

        transform: Translate {
            id: highLowTranslate

            x: Math.round(16 * Theming.paddingMultiplier)
        }

        SlideAnim {
            id: highLowAnim

            target: highLowText
            slide: highLowTranslate
            offset: Math.round(16 * Theming.paddingMultiplier)
            delayBase: 200
        }
    }

    // Precipitation
    Text {
        id: precipDetailText

        Layout.preferredHeight: Theming.iconSizeMd
        verticalAlignment: Text.AlignVCenter

        text: "Precipitation: " + (MatusWeatherService.precipitation !== "" ? MatusWeatherService.precipitation : "--")
        color: Theming.withAlpha(Theming.surfaceOn, 0.75)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesMedium
        opacity: 0.0

        transform: Translate {
            id: precipTranslate

            x: Math.round(16 * Theming.paddingMultiplier)
        }

        SlideAnim {
            id: precipAnim

            target: precipDetailText
            slide: precipTranslate
            offset: Math.round(16 * Theming.paddingMultiplier)
            delayBase: 220
        }
    }

    // Humidity
    Text {
        id: humidityDetailText

        Layout.preferredHeight: Theming.iconSizeMd
        verticalAlignment: Text.AlignVCenter

        text: "Humidity: " + (MatusWeatherService.humidity !== "" ? MatusWeatherService.humidity : "--")
        color: Theming.withAlpha(Theming.surfaceOn, 0.75)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesMedium
        opacity: 0.0

        transform: Translate {
            id: humidityTranslate

            x: Math.round(16 * Theming.paddingMultiplier)
        }

        SlideAnim {
            id: humidityAnim

            target: humidityDetailText
            slide: humidityTranslate
            offset: Math.round(16 * Theming.paddingMultiplier)
            delayBase: 240
        }
    }

    // Cloud cover
    Text {
        id: cloudsDetailText

        Layout.preferredHeight: Theming.iconSizeMd
        verticalAlignment: Text.AlignVCenter

        text: "Clouds: " + (MatusWeatherService.cloudCover !== "" ? MatusWeatherService.cloudCover : "--")
        color: Theming.withAlpha(Theming.surfaceOn, 0.75)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesMedium
        opacity: 0.0

        transform: Translate {
            id: cloudsTranslate

            x: Math.round(16 * Theming.paddingMultiplier)
        }

        SlideAnim {
            id: cloudsAnim

            target: cloudsDetailText
            slide: cloudsTranslate
            offset: Math.round(16 * Theming.paddingMultiplier)
            delayBase: 260
        }
    }

    // Wind
    Text {
        id: windDetailText

        Layout.preferredHeight: Theming.iconSizeMd
        verticalAlignment: Text.AlignVCenter

        text: "Wind: " + (MatusWeatherService.windSpeed !== "" ? MatusWeatherService.windSpeed : "--")
        color: Theming.withAlpha(Theming.surfaceOn, 0.75)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesMedium
        opacity: 0.0

        transform: Translate {
            id: windTranslate

            x: Math.round(16 * Theming.paddingMultiplier)
        }

        SlideAnim {
            id: windAnim

            target: windDetailText
            slide: windTranslate
            offset: Math.round(16 * Theming.paddingMultiplier)
            delayBase: 280
        }
    }
}

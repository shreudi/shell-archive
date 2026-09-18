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
        condText.resetSlide();
        feelsText.resetSlide();
        highLowText.resetSlide();
        precipText.resetSlide();
        humidityText.resetSlide();
        cloudsText.resetSlide();
        windText.resetSlide();
    }

    function startEntrance() {
        condText.startSlide();
        feelsText.startSlide();
        highLowText.startSlide();
        precipText.startSlide();
        humidityText.startSlide();
        cloudsText.startSlide();
        windText.startSlide();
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
    DetailText {
        id: condText

        text: (MatusWeatherService.description || "").toLowerCase()
        color: Theming.surfaceOn
        font.pixelSize: Theming.fontSizeLarger
        slideDelay: 160
    }

    // Feels like
    DetailText {
        id: feelsText

        text: "Feels like " + (MatusWeatherService.feelsLike !== "" ? MatusWeatherService.feelsLike : "--")
        color: Theming.withAlpha(Theming.surfaceOn, 0.95)
        slideDelay: 180
    }

    // High / Low
    DetailText {
        id: highLowText

        text: {
            const forecast = MatusWeatherService.dailyForecast;
            if (!forecast || forecast.length === 0)
                return "Low: -- | High: --";
            return "Low: " + forecast[0].low + " | High: " + forecast[0].high;
        }
        color: Theming.withAlpha(Theming.surfaceOn, 0.85)
        slideDelay: 200
    }

    // Precipitation
    DetailText {
        id: precipText

        text: "Precipitation: " + (MatusWeatherService.precipitation !== "" ? MatusWeatherService.precipitation : "--")
        slideDelay: 220
    }

    // Humidity
    DetailText {
        id: humidityText

        text: "Humidity: " + (MatusWeatherService.humidity !== "" ? MatusWeatherService.humidity : "--")
        slideDelay: 240
    }

    // Cloud cover
    DetailText {
        id: cloudsText

        text: "Clouds: " + (MatusWeatherService.cloudCover !== "" ? MatusWeatherService.cloudCover : "--")
        slideDelay: 260
    }

    // Wind
    DetailText {
        id: windText

        text: "Wind: " + (MatusWeatherService.windSpeed !== "" ? MatusWeatherService.windSpeed : "--")
        slideDelay: 280
    }

    // Shared detail line: icon-size row with a staggered slide-in entrance.
    // Default styling is the dimmed metric tier; the condition line overrides
    // color and font size.
    component DetailText: Text {
        id: detail

        property int slideDelay: 0

        function resetSlide() {
            detailAnim.reset();
        }

        function startSlide() {
            detailAnim.start();
        }

        Layout.preferredHeight: Theming.iconSizeMd
        verticalAlignment: Text.AlignVCenter
        color: Theming.withAlpha(Theming.surfaceOn, 0.75)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesMedium
        opacity: 0.0

        transform: Translate {
            id: detailTranslate

            x: Math.round(16 * Theming.paddingMultiplier)
        }

        SlideAnim {
            id: detailAnim

            target: detail
            slide: detailTranslate
            offset: Math.round(16 * Theming.paddingMultiplier)
            delayBase: detail.slideDelay
        }
    }
}

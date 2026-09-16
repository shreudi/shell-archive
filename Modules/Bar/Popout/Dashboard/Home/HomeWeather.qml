pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Dashboard home weather card content (Material 3 Expressive / Pixel Weather
// design): hero temperature, condition badge, location + feels-like chips, and
// ambient metric capsules. The dynamic atmospheric background (sky gradient,
// stars, clouds, rain, snow, lightning) now lives in DashboardWeather — this
// card is content-only, relying on its parent Rectangle's primaryContainer bg.
Item {
    id: root

    // --- Public API ---
    enum TestMode {
        Off,
        ClearDay,
        ClearNight,
        Clouds,
        Rain,
        Snow,
        Thunderstorm,
        Fog
    }

    property bool isOpen: false
    property int testMode: HomeWeather.TestMode.Off

    // --- Layout & Geometry ---
    readonly property int cardMargin: Math.round(14 * Theming.paddingMultiplier)
    readonly property int heroIconSize: Math.round(76 * Theming.paddingMultiplier)

    // --- Local State ---
    readonly property bool isNight: {
        if (root.testMode === HomeWeather.TestMode.ClearNight)
            return true;
        if (root.testMode === HomeWeather.TestMode.ClearDay)
            return false;
        return !MatusWeatherService.isDay;
    }
    readonly property string weatherEffect: {
        switch (root.testMode) {
        case HomeWeather.TestMode.ClearDay:
        case HomeWeather.TestMode.ClearNight:
            return "clear";
        case HomeWeather.TestMode.Clouds:
            return "clouds";
        case HomeWeather.TestMode.Rain:
            return "rain";
        case HomeWeather.TestMode.Snow:
            return "snow";
        case HomeWeather.TestMode.Thunderstorm:
            return "thunderstorm";
        case HomeWeather.TestMode.Fog:
            return "fog";
        default:
            const icon = (MatusWeatherService.iconName || "").toLowerCase();
            const desc = (MatusWeatherService.description || "").toLowerCase();
            if (icon.includes("thunder") || desc.includes("thunder"))
                return "thunderstorm";
            if (icon.includes("snow") || desc.includes("snow"))
                return "snow";
            if (icon.includes("rain") || desc.includes("rain") || desc.includes("drizzle"))
                return "rain";
            if (icon.includes("fog") || desc.includes("fog"))
                return "fog";
            if (icon.includes("cloud") || desc.includes("cloud") || desc.includes("overcast"))
                return "clouds";
            if (icon.includes("clear") || desc.includes("clear"))
                return "clear";
            return "clear";
        }
    }
    readonly property string activeIconName: {
        switch (root.testMode) {
        case HomeWeather.TestMode.ClearDay:
            return "clear_day";
        case HomeWeather.TestMode.ClearNight:
            return "clear_night";
        case HomeWeather.TestMode.Clouds:
            return "cloud";
        case HomeWeather.TestMode.Rain:
            return "rainy";
        case HomeWeather.TestMode.Snow:
            return "cloudy_snowing";
        case HomeWeather.TestMode.Thunderstorm:
            return "thunderstorm";
        case HomeWeather.TestMode.Fog:
            return "foggy";
        default:
            return MatusWeatherService.iconName;
        }
    }
    readonly property string activeDescription: {
        switch (root.testMode) {
        case HomeWeather.TestMode.ClearDay:
        case HomeWeather.TestMode.ClearNight:
            return "Clear";
        case HomeWeather.TestMode.Clouds:
            return "Overcast";
        case HomeWeather.TestMode.Rain:
            return "Rainy";
        case HomeWeather.TestMode.Snow:
            return "Snowing";
        case HomeWeather.TestMode.Thunderstorm:
            return "Thunderstorm";
        case HomeWeather.TestMode.Fog:
            return "Foggy";
        default:
            return MatusWeatherService.description;
        }
    }
    readonly property string activeTemperature: {
        if (root.testMode !== HomeWeather.TestMode.Off) {
            switch (root.testMode) {
            case HomeWeather.TestMode.ClearDay:
                return "26°";
            case HomeWeather.TestMode.ClearNight:
                return "17°";
            case HomeWeather.TestMode.Clouds:
                return "20°";
            case HomeWeather.TestMode.Rain:
                return "16°";
            case HomeWeather.TestMode.Snow:
                return "-2°";
            case HomeWeather.TestMode.Thunderstorm:
                return "19°";
            case HomeWeather.TestMode.Fog:
                return "14°";
            }
        }
        return MatusWeatherService.loading ? "--" : MatusWeatherService.temperature;
    }
    readonly property string activeLocation: {
        if (root.testMode !== HomeWeather.TestMode.Off)
            return "Tokyo";
        return MatusWeatherService.location !== "" ? MatusWeatherService.location : "Local";
    }
    readonly property string activeFeelsLike: {
        if (root.testMode !== HomeWeather.TestMode.Off) {
            switch (root.testMode) {
            case HomeWeather.TestMode.ClearDay:
                return "28°";
            case HomeWeather.TestMode.ClearNight:
                return "16°";
            case HomeWeather.TestMode.Clouds:
                return "19°";
            case HomeWeather.TestMode.Rain:
                return "15°";
            case HomeWeather.TestMode.Snow:
                return "-5°";
            case HomeWeather.TestMode.Thunderstorm:
                return "18°";
            case HomeWeather.TestMode.Fog:
                return "13°";
            }
        }
        return MatusWeatherService.feelsLike !== "" ? MatusWeatherService.feelsLike : root.activeTemperature;
    }
    readonly property string activeWindSpeed: {
        if (root.testMode !== HomeWeather.TestMode.Off)
            return "14 km/h";
        return MatusWeatherService.windSpeed !== "" ? MatusWeatherService.windSpeed : "--";
    }
    readonly property string activeHumidity: {
        if (root.testMode !== HomeWeather.TestMode.Off)
            return "62%";
        return MatusWeatherService.humidity !== "" ? MatusWeatherService.humidity : "--";
    }

    // Material 3 Expressive shape preset mapped to weather condition
    readonly property var heroShapePreset: {
        switch (root.weatherEffect) {
        case "clear":
            return root.isNight ? MaterialShape.Shape.Cookie9Sided : MaterialShape.Shape.Cookie12Sided;
        case "clouds":
            return MaterialShape.Shape.Cookie9Sided;
        case "rain":
            return MaterialShape.Shape.Pentagon;
        case "snow":
            return MaterialShape.Shape.SoftBurst;
        case "thunderstorm":
            return MaterialShape.Shape.Boom;
        case "fog":
            return MaterialShape.Shape.Oval;
        default:
            return MaterialShape.Shape.Cookie9Sided;
        }
    }

    // --- Functions ---
    // Reset every element to its pre-entrance state — the warm loader keeps
    // this content alive between opens, so each open must restart cleanly
    function resetEntrance() {
        shapeAnim.reset();
        locPillAnim.reset();
        statusPillAnim.reset();
        tempAnim.reset();
        descAnim.reset();
        metricsAnim.reset();
    }

    function startEntrance() {
        shapeAnim.start();
        locPillAnim.start();
        statusPillAnim.start();
        tempAnim.start();
        descAnim.start();
        metricsAnim.start();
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

    // Content: top header row + hero body row
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.cardMargin
        spacing: Math.round(8 * Theming.paddingMultiplier)

        // Top bar: Location chip (left) + Feels-like status capsule (right)
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * Theming.paddingMultiplier)

            // Location pill
            Rectangle {
                id: locPill

                implicitWidth: locRow.implicitWidth + Math.round(16 * Theming.paddingMultiplier)
                implicitHeight: Math.round(26 * Theming.paddingMultiplier)
                radius: Theming.radiusPill
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.12)
                opacity: 0.0

                transform: Translate {
                    id: locTranslate

                    x: -Math.round(24 * Theming.paddingMultiplier)
                }

                SlideAnim {
                    id: locPillAnim

                    target: locPill
                    slide: locTranslate
                    offset: -Math.round(24 * Theming.paddingMultiplier)
                    delayBase: 60
                }

                RowLayout {
                    id: locRow

                    anchors.centerIn: parent
                    spacing: Math.round(4 * Theming.fontMultiplier)

                    MatusIcon {
                        text: "location_on"
                        color: Theming.primaryContainerOn
                        font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                    }

                    Text {
                        text: root.activeLocation
                        color: Theming.primaryContainerOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallest
                        font.variableAxes: Theming.fontAxesBold
                        elide: Text.ElideRight
                        Layout.maximumWidth: Math.round(110 * Theming.paddingMultiplier)
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }

            // Feels-like status pill
            Rectangle {
                id: statusPill

                implicitWidth: statusRow.implicitWidth + Math.round(16 * Theming.paddingMultiplier)
                implicitHeight: Math.round(26 * Theming.paddingMultiplier)
                radius: Theming.radiusPill
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.1)
                opacity: 0.0

                transform: Translate {
                    id: statusTranslate

                    x: Math.round(24 * Theming.paddingMultiplier)
                }

                SlideAnim {
                    id: statusPillAnim

                    target: statusPill
                    slide: statusTranslate
                    offset: Math.round(24 * Theming.paddingMultiplier)
                    delayBase: 100
                }

                RowLayout {
                    id: statusRow

                    anchors.centerIn: parent
                    spacing: Math.round(4 * Theming.fontMultiplier)

                    MatusIcon {
                        text: "thermostat"
                        color: Theming.primaryContainerOn
                        font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                        opacity: 0.8
                    }

                    Text {
                        text: "Feels " + root.activeFeelsLike
                        color: Theming.primaryContainerOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallest
                        font.variableAxes: Theming.fontAxesDemiBold
                    }
                }
            }
        }

        // Hero body row: Temperature & details on left, Expressive M3 Shape badge on right
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Math.round(12 * Theming.paddingMultiplier)

            // Left column: Hero temperature + condition subtitle + metric capsules
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Math.round(2 * Theming.paddingMultiplier)

                // Temperature digits
                Text {
                    id: titleText

                    text: root.activeTemperature
                    color: Theming.primaryContainerOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(44 * Theming.fontMultiplier)
                    // wght 900 — maximum bold expressive glyph
                    font.variableAxes: ({
                            "wght": 900,
                            "wdth": 100
                        })
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    opacity: 0.0
                    scale: 0.9

                    PopAnim {
                        id: tempAnim

                        target: titleText
                        delayBase: 140
                    }
                }

                // Condition description
                Text {
                    id: subtitleText

                    text: root.activeDescription
                    color: Theming.primaryContainerOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(15 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesDemiBold
                    opacity: 0.0
                    elide: Text.ElideRight
                    Layout.fillWidth: true

                    FadeAnim {
                        id: descAnim

                        target: subtitleText
                        delayBase: 180
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Ambient metric capsules row (wind & humidity)
                RowLayout {
                    id: metricsRow

                    spacing: Math.round(8 * Theming.paddingMultiplier)
                    opacity: 0.0

                    FadeAnim {
                        id: metricsAnim

                        target: metricsRow
                        delayBase: 220
                    }

                    // Wind capsule
                    RowLayout {
                        spacing: Math.round(3 * Theming.fontMultiplier)

                        MatusIcon {
                            text: "air"
                            color: Theming.primaryContainerOn
                            opacity: 0.7
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                        }

                        Text {
                            text: root.activeWindSpeed
                            color: Theming.primaryContainerOn
                            opacity: 0.75
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallest
                            font.variableAxes: Theming.fontAxesRegular
                        }
                    }

                    // Divider dot
                    Rectangle {
                        width: Math.round(3 * Theming.paddingMultiplier)
                        height: width
                        radius: width / 2
                        color: Theming.primaryContainerOn
                        opacity: 0.4
                    }

                    // Humidity capsule
                    RowLayout {
                        spacing: Math.round(3 * Theming.fontMultiplier)

                        MatusIcon {
                            text: "humidity_mid"
                            color: Theming.primaryContainerOn
                            opacity: 0.7
                            font.pixelSize: Math.round(13 * Theming.fontMultiplier)
                        }

                        Text {
                            text: root.activeHumidity
                            color: Theming.primaryContainerOn
                            opacity: 0.75
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallest
                            font.variableAxes: Theming.fontAxesRegular
                        }
                    }
                }
            }

            // Right column: Material 3 Expressive morphing shape condition badge
            Item {
                id: iconSlot

                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                implicitWidth: root.heroIconSize
                implicitHeight: root.heroIconSize

                MaterialShape {
                    id: heroShape

                    anchors.centerIn: parent
                    implicitSize: root.heroIconSize
                    shape: root.heroShapePreset
                    color: Theming.primary
                    scale: 0.8
                    rotation: -15

                    ShapeSettleAnim {
                        id: shapeAnim

                        target: heroShape
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: root.activeIconName
                    fill: 1
                    color: Theming.primaryOn
                    font.pixelSize: Math.round(root.heroIconSize * 0.46)
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Hero left column: time-of-day greeting, temperature, location, condition icon,
// and the sunrise/sunset column. Elements enter with staggered animations each time the dashboard opens.
RowLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    // Hero shape mapped to the weather condition (same preset table as HomeWeather)
    readonly property var heroShapePreset: {
        switch (MatusWeatherService.weatherEffect) {
        case "clear":
            return MatusWeatherService.isDay ? MaterialShape.Shape.Sunny : MaterialShape.Shape.Cookie9Sided;
        case "clouds":
            return MaterialShape.Shape.Puffy;
        case "rain":
            return MaterialShape.Shape.Pentagon;
        case "snow":
            return MaterialShape.Shape.Cookie6Sided;
        case "thunderstorm":
            return MaterialShape.Shape.Boom;
        case "fog":
            return MaterialShape.Shape.Puffy;
        default:
            return MaterialShape.Shape.Cookie9Sided;
        }
    }

    // Time-of-day greeting (mirrors AtAGlance timePeriod)
    readonly property string greeting: {
        const h = clock.hours;
        if (h >= 5 && h < 12)
            return "Good morning";
        if (h >= 12 && h < 17)
            return "Good afternoon";
        if (h >= 17 && h < 21)
            return "Good evening";
        if (h >= 21)
            return "Good night";
        return "Late night";
    }

    // --- Layout & Geometry ---
    readonly property int heroIconSize: Math.round(92 * Theming.paddingMultiplier)

    // --- Functions ---
    // Reset every element to its pre-entrance state — the warm loader keeps
    // this content alive between opens, so each open must restart cleanly
    function resetEntrance() {
        greetAnim.reset();
        tempAnim.reset();
        locAnim.reset();
        shapeAnim.reset();
        heroIconAnim.reset();
    }

    function startEntrance() {
        greetAnim.start();
        tempAnim.start();
        locAnim.start();
        shapeAnim.start();
        heroIconAnim.start();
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

    spacing: Math.round(16 * Theming.spacingMultiplier)

    SystemClock {
        id: clock

        precision: SystemClock.Hours
    }

    // Left column: greeting, temperature, location, and shape badge
    ColumnLayout {
        Layout.fillHeight: true
        spacing: Theming.spacingXs

        // Greeting kicker
        Text {
            id: greetingText

            text: root.greeting
            color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeHugeass
            font.variableAxes: Theming.fontAxesBold
            opacity: 0.0

            transform: Translate {
                id: greetTranslate

                x: -Math.round(16 * Theming.paddingMultiplier)
            }

            SlideAnim {
                id: greetAnim

                target: greetingText
                slide: greetTranslate
                offset: -Math.round(16 * Theming.paddingMultiplier)
                delayBase: 60
            }
        }

        // Temperature — hero display
        Text {
            id: tempText

            text: MatusWeatherService.loading ? "--" : MatusWeatherService.temperature
            color: Theming.primaryContainerOn
            font.family: Theming.fontFamily
            font.pixelSize: Math.round(44 * Theming.fontMultiplier)
            font.variableAxes: ({
                    "wght": 900,
                    "wdth": 100
                })
            opacity: 0.0
            scale: 0.9

            PopAnim {
                id: tempAnim

                target: tempText
                delayBase: 100
            }
        }

        // Location
        Text {
            id: locText

            text: MatusWeatherService.location !== "" ? MatusWeatherService.location : "Local"
            color: Theming.primaryContainerOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeHugeass
            font.variableAxes: Theming.fontAxesDemiBold
            elide: Text.ElideRight
            Layout.fillWidth: true
            opacity: 0.0

            transform: Translate {
                id: locTranslate

                x: -Math.round(16 * Theming.paddingMultiplier)
            }

            SlideAnim {
                id: locAnim

                target: locText
                slide: locTranslate
                offset: -Math.round(16 * Theming.paddingMultiplier)
                delayBase: 140
            }
        }

        // Prominent M3 expressive condition shape with weather icon
        Item {
            id: iconSlot

            Layout.alignment: Qt.AlignLeft
            implicitWidth: root.heroIconSize
            implicitHeight: root.heroIconSize

            MaterialShape {
                id: heroShape

                anchors.centerIn: parent
                implicitSize: root.heroIconSize
                shape: root.heroShapePreset
                color: Theming.primary
                scale: 0.85
                rotation: -12

                ShapeSettleAnim {
                    id: shapeAnim

                    target: heroShape
                }
            }

            MatusIcon {
                id: heroIcon

                anchors.centerIn: parent
                text: MatusWeatherService.iconName || "cloud"
                fill: 1
                color: Theming.primaryOn
                font.pixelSize: Math.round(root.heroIconSize * 0.48)
                opacity: 0.0
                scale: 0.85

                PopAnim {
                    id: heroIconAnim

                    target: heroIcon
                    delayBase: 140
                }
            }
        }
    }

    // Sunrise / Sunset column
    WeatherHeroSun {
        Layout.fillHeight: true
        isOpen: root.isOpen
    }
}

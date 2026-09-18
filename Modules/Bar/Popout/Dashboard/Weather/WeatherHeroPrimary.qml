pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Hero left column: time-of-day greeting, temperature, location, condition icon cluster,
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

    // Accent shapes are drawn randomly from this pool, re-rolled each open
    readonly property var accentPool: [MaterialShape.Shape.Flower, MaterialShape.Shape.Sunny, MaterialShape.Shape.VerySunny, MaterialShape.Shape.Puffy, MaterialShape.Shape.PuffyDiamond, MaterialShape.Shape.ClamShell, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Bun, MaterialShape.Shape.Gem, MaterialShape.Shape.Ghostish, MaterialShape.Shape.Burst]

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
    readonly property int heroIconSize: Math.round(80 * Theming.paddingMultiplier)

    // --- Functions ---
    // Reset every element to its pre-entrance state — the warm loader keeps
    // this content alive between opens, so each open must restart cleanly
    function resetEntrance() {
        greetAnim.reset();
        tempAnim.reset();
        locAnim.reset();
        shapeAnim.reset();
        accent1Anim.reset();
        accent2Anim.reset();
        heroIconAnim.reset();
    }

    function startEntrance() {
        greetAnim.start();
        tempAnim.start();
        locAnim.start();
        shapeAnim.start();
        accent1Anim.start();
        accent2Anim.start();
        heroIconAnim.start();
    }

    // Fresh random accent presets each open — the shapes morph via their settle anims
    function rerollAccents() {
        accentTop.shape = accentPool[Math.floor(Math.random() * accentPool.length)];
        accentBottom.shape = accentPool[Math.floor(Math.random() * accentPool.length)];
    }

    onIsOpenChanged: {
        if (!isOpen)
            return;
        rerollAccents();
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

    // Left column: greeting, temperature, location, and shape cluster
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

        RowLayout {
            Layout.fillWidth: true

            Item {
                Layout.fillWidth: true
            }

            // M3 shape cluster with weather icon
            Item {
                id: iconSlot

                Layout.fillWidth: true
                implicitWidth: root.heroIconSize + Math.round(16 * Theming.paddingMultiplier)
                implicitHeight: root.heroIconSize + Math.round(16 * Theming.paddingMultiplier)

                MaterialShape {
                    id: accentTop

                    anchors.top: parent.top
                    anchors.right: parent.right
                    implicitSize: Math.round(14 * Theming.paddingMultiplier)
                    shape: MaterialShape.Shape.Flower
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.10)
                    rotation: 20

                    ShapeSettleAnim {
                        id: accent1Anim

                        target: accentTop
                        delayBase: 200
                        fromRotation: 40
                        fromScale: 0.4
                    }
                }

                MaterialShape {
                    id: accentBottom

                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    implicitSize: Math.round(12 * Theming.paddingMultiplier)
                    shape: MaterialShape.Shape.Diamond
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.08)
                    rotation: -10

                    ShapeSettleAnim {
                        id: accent2Anim

                        target: accentBottom
                        delayBase: 260
                        fromRotation: -30
                        fromScale: 0.3
                    }
                }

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
                    id: heroIcon

                    anchors.centerIn: parent
                    text: MatusWeatherService.iconName || "cloud"
                    fill: 1
                    color: Theming.primaryOn
                    font.pixelSize: Math.round(root.heroIconSize * 0.48)
                    opacity: 0.0
                    scale: 0.8

                    PopAnim {
                        id: heroIconAnim

                        target: heroIcon
                        delayBase: 140
                    }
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

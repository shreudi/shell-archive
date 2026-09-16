pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Weather hero card: big typography left, circular stat rings middle,
// M3 shape cluster with the condition icon right. The card hosts the full
// atmospheric particle artwork (night stars, drifting clouds, rain, snow,
// lightning) masked to its rounded corners, selected by weather effect.
// Elements enter with staggered animations each time the dashboard opens.
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // Shape preset driving the hero cluster — also feeds the section
    // header accents in WeatherHourly / WeatherDaily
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

    // --- Local State ---
    readonly property bool isNight: !MatusWeatherService.isDay
    readonly property string weatherEffect: {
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
        return "clear";
    }

    // Accent shapes flanking the hero cluster
    readonly property var accentShape1: {
        switch (root.weatherEffect) {
        case "clear":
            return root.isNight ? MaterialShape.Shape.Flower : MaterialShape.Shape.Sunny;
        case "clouds":
            return MaterialShape.Shape.Puffy;
        case "rain":
            return MaterialShape.Shape.ClamShell;
        case "snow":
            return MaterialShape.Shape.Clover4Leaf;
        case "thunderstorm":
            return MaterialShape.Shape.SoftBoom;
        case "fog":
            return MaterialShape.Shape.Bun;
        default:
            return MaterialShape.Shape.Flower;
        }
    }
    readonly property var accentShape2: {
        switch (root.weatherEffect) {
        case "clear":
            return root.isNight ? MaterialShape.Shape.Diamond : MaterialShape.Shape.VerySunny;
        case "clouds":
            return MaterialShape.Shape.PuffyDiamond;
        case "rain":
            return MaterialShape.Shape.Gem;
        case "snow":
            return MaterialShape.Shape.Ghostish;
        case "thunderstorm":
            return MaterialShape.Shape.Burst;
        case "fog":
            return MaterialShape.Shape.Pill;
        default:
            return MaterialShape.Shape.Diamond;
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

    // Ring values parsed from service strings ("62%", "14 km/h", "40%")
    readonly property real humidityValue: {
        const v = parseInt(MatusWeatherService.humidity);
        return isNaN(v) ? 0 : v / 100;
    }
    readonly property real cloudValue: {
        const v = parseInt(MatusWeatherService.cloudCover);
        return isNaN(v) ? 0 : v / 100;
    }
    readonly property real windValue: {
        const v = parseInt(MatusWeatherService.windSpeed);
        return isNaN(v) ? 0 : Math.min(v / 40, 1);
    }
    readonly property real precipValue: {
        const v = parseFloat(MatusWeatherService.precipitation);
        return isNaN(v) ? 0 : Math.min(v / 10, 1);
    }

    // Raw metric strings for the value labels under the rings
    readonly property string humidityText: MatusWeatherService.humidity !== "" ? MatusWeatherService.humidity : "--"
    readonly property string cloudText: MatusWeatherService.cloudCover !== "" ? MatusWeatherService.cloudCover : "--"
    readonly property string windText: MatusWeatherService.windSpeed !== "" ? MatusWeatherService.windSpeed : "--"
    readonly property string precipText: MatusWeatherService.precipitation !== "" ? MatusWeatherService.precipitation : "--"

    readonly property real tintOpacity: {
        if (root.weatherEffect === "thunderstorm")
            return 0.12;
        if (root.isNight)
            return 0.08;
        if (root.weatherEffect === "rain" || root.weatherEffect === "snow")
            return 0.07;
        return 0.04;
    }

    // --- Layout & Geometry ---
    readonly property int heroPadding: Math.round(20 * Theming.paddingMultiplier)
    readonly property int heroIconSize: Math.round(92 * Theming.paddingMultiplier)
    readonly property int statRingSize: Math.round(54 * Theming.paddingMultiplier)

    // --- Functions ---
    // Reset every element to its pre-entrance state — the warm loader keeps
    // this content alive between opens, so each open must restart cleanly
    function resetEntrance() {
        shapeAnim.reset();
        accent1Anim.reset();
        accent2Anim.reset();
        greetAnim.reset();
        tempAnim.reset();
        locAnim.reset();
        feelsAnim.reset();
        heroIconAnim.reset();
        statsAnim.reset();
    }

    function startEntrance() {
        shapeAnim.start();
        accent1Anim.start();
        accent2Anim.start();
        greetAnim.start();
        tempAnim.start();
        locAnim.start();
        feelsAnim.start();
        heroIconAnim.start();
        statsAnim.start();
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

    radius: Theming.radiusLg
    color: Theming.primaryContainer

    SystemClock {
        id: clock

        precision: SystemClock.Hours
    }

    // Atmospheric particle artwork
    Item {
        id: dynamicArtwork

        anchors.fill: parent
        layer.enabled: root.isOpen && root.opacity > 0.01
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: heroMask
            maskSpreadAtMin: 1.0
            maskThresholdMin: 0.5
        }

        Rectangle {
            id: heroMask

            anchors.fill: parent
            radius: root.radius
            visible: false
            layer.enabled: true
            layer.smooth: true
        }

        Rectangle {
            anchors.fill: parent
            color: Theming.withAlpha(Theming.primary, root.tintOpacity)
        }

        // Night stars
        Item {
            id: starsLayer

            anchors.fill: parent
            visible: root.isNight && (root.weatherEffect === "clear" || root.weatherEffect === "clouds" || root.weatherEffect === "fog")
            opacity: root.weatherEffect === "clear" ? 1.0 : 0.45

            Repeater {
                model: 28

                delegate: Rectangle {
                    id: star

                    required property int index

                    property real fracX: ((index * 97 + 13) % 100) / 100.0
                    property real fracY: ((index * 61 + 7) % 80) / 100.0
                    property real starSize: Math.max(1.5, (1.5 + ((index * 3) % 4) * 0.5) * Theming.paddingMultiplier)

                    x: fracX * starsLayer.width
                    y: fracY * starsLayer.height
                    width: starSize
                    height: starSize
                    radius: starSize / 2
                    color: Theming.primaryContainerOn
                    opacity: 0.2 + ((index * 19) % 50) / 100.0

                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: root.isOpen && starsLayer.visible

                        NumberAnimation {
                            to: 0.08
                            duration: 1200 + (star.index * 230) % 1800
                            easing.type: Easing.InOutSine
                        }

                        NumberAnimation {
                            to: 0.8
                            duration: 1000 + (star.index * 310) % 1600
                            easing.type: Easing.InOutSine
                        }
                    }
                }
            }
        }

        // Drifting clouds
        Item {
            id: cloudsLayer

            anchors.fill: parent
            visible: ["clouds", "rain", "snow", "thunderstorm", "fog"].includes(root.weatherEffect)

            Repeater {
                model: 3

                delegate: Rectangle {
                    id: bgCloud

                    required property int index

                    readonly property real cloudWidth: parent.width * 0.55
                    readonly property real cloudHeight: Math.round(44 * Theming.paddingMultiplier)
                    readonly property bool fromRight: index % 2 !== 0

                    y: Math.round((4 + index * 22) * Theming.paddingMultiplier)
                    width: cloudWidth
                    height: cloudHeight
                    radius: height / 2
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.05)

                    NumberAnimation on x {
                        from: bgCloud.fromRight ? parent.width + 50 * Theming.paddingMultiplier : -bgCloud.cloudWidth - 50 * Theming.paddingMultiplier
                        to: bgCloud.fromRight ? -bgCloud.cloudWidth - 50 * Theming.paddingMultiplier : parent.width + 50 * Theming.paddingMultiplier
                        duration: 36000 + bgCloud.index * 8000
                        loops: Animation.Infinite
                        running: root.isOpen && cloudsLayer.visible
                    }
                }
            }

            Repeater {
                model: 3

                delegate: Rectangle {
                    id: fgCloud

                    required property int index

                    readonly property real cloudWidth: parent.width * 0.38
                    readonly property real cloudHeight: Math.round(30 * Theming.paddingMultiplier)
                    readonly property bool fromRight: index % 2 === 0

                    y: Math.round((28 + index * 18) * Theming.paddingMultiplier)
                    width: cloudWidth
                    height: cloudHeight
                    radius: height / 2
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.08)

                    NumberAnimation on x {
                        from: fgCloud.fromRight ? parent.width + 40 * Theming.paddingMultiplier : -fgCloud.cloudWidth - 40 * Theming.paddingMultiplier
                        to: fgCloud.fromRight ? -fgCloud.cloudWidth - 40 * Theming.paddingMultiplier : parent.width + 40 * Theming.paddingMultiplier
                        duration: 24000 + fgCloud.index * 5000
                        loops: Animation.Infinite
                        running: root.isOpen && cloudsLayer.visible
                    }
                }
            }
        }

        // Rain drops
        Item {
            id: rainLayer

            anchors.fill: parent
            visible: root.weatherEffect === "rain" || root.weatherEffect === "thunderstorm"

            Repeater {
                model: 32

                delegate: Rectangle {
                    id: rainDrop

                    required property int index

                    property real fracX: ((index * 41 + 19) % 100) / 100.0
                    property real fallSpeed: 460 + (index * 37) % 220
                    property int delay: (index * 67) % 900

                    x: fracX * rainLayer.width
                    y: -Math.round(20 * Theming.paddingMultiplier)
                    width: Math.max(1, Math.round(1.5 * Theming.paddingMultiplier))
                    height: Math.round(14 * Theming.paddingMultiplier)
                    radius: width / 2
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.3)
                    opacity: 0.8

                    SequentialAnimation {
                        loops: Animation.Infinite
                        running: root.isOpen && rainLayer.visible

                        PauseAnimation {
                            duration: rainDrop.delay
                        }

                        NumberAnimation {
                            target: rainDrop
                            property: "y"
                            from: -Math.round(20 * Theming.paddingMultiplier)
                            to: rainLayer.height + Math.round(20 * Theming.paddingMultiplier)
                            duration: rainDrop.fallSpeed
                            easing.type: Easing.Linear
                        }

                        ScriptAction {
                            script: {
                                rainDrop.fracX = Math.random();
                            }
                        }
                    }
                }
            }
        }

        // Snowflakes
        Item {
            id: snowLayer

            anchors.fill: parent
            visible: root.weatherEffect === "snow"

            Repeater {
                model: 24

                delegate: Rectangle {
                    id: snowflake

                    required property int index

                    property real fracX: ((index * 59 + 11) % 100) / 100.0
                    property real fallSpeed: 4500 + (index * 190) % 2200
                    property real flakeSize: Math.max(2, (2.5 + (index % 3) * 1.2) * Theming.paddingMultiplier)

                    x: fracX * snowLayer.width
                    y: -Math.round(10 * Theming.paddingMultiplier)
                    width: flakeSize
                    height: flakeSize
                    radius: flakeSize / 2
                    color: Theming.primaryContainerOn
                    opacity: 0.4 + (index % 4) * 0.1

                    transform: Translate {
                        id: snowSway
                    }

                    NumberAnimation on y {
                        from: -Math.round(15 * Theming.paddingMultiplier)
                        to: snowLayer.height + Math.round(15 * Theming.paddingMultiplier)
                        duration: snowflake.fallSpeed
                        loops: Animation.Infinite
                        running: root.isOpen && snowLayer.visible
                    }

                    SequentialAnimation {
                        loops: Animation.Infinite
                        running: root.isOpen && snowLayer.visible

                        NumberAnimation {
                            target: snowSway
                            property: "x"
                            to: Math.round(14 * Theming.paddingMultiplier)
                            duration: snowflake.fallSpeed / 2
                            easing.type: Easing.InOutSine
                        }

                        NumberAnimation {
                            target: snowSway
                            property: "x"
                            to: -Math.round(14 * Theming.paddingMultiplier)
                            duration: snowflake.fallSpeed / 2
                            easing.type: Easing.InOutSine
                        }
                    }
                }
            }
        }

        // Lightning flash
        Rectangle {
            id: lightningFlash

            anchors.fill: parent
            color: Theming.primaryContainerOn
            opacity: 0.0
            visible: root.weatherEffect === "thunderstorm"

            SequentialAnimation {
                loops: Animation.Infinite
                running: root.isOpen && lightningFlash.visible

                PauseAnimation {
                    duration: 4500
                }

                NumberAnimation {
                    target: lightningFlash
                    property: "opacity"
                    to: 0.18
                    duration: 50
                }

                NumberAnimation {
                    target: lightningFlash
                    property: "opacity"
                    to: 0.0
                    duration: 70
                }

                NumberAnimation {
                    target: lightningFlash
                    property: "opacity"
                    to: 0.28
                    duration: 60
                }

                NumberAnimation {
                    target: lightningFlash
                    property: "opacity"
                    to: 0.0
                    duration: 250
                }

                PauseAnimation {
                    duration: 3000
                }
            }
        }
    }

    // Hero content: big text left / stat rings middle / shapes right
    Item {
        anchors.fill: parent
        anchors.margins: root.heroPadding

        // Middle: circular stat rings (humidity / clouds / wind / precip)
        // Explicitly centered in parent so it is always dead-center in the hero card
        RowLayout {
            id: statsRow

            anchors.centerIn: parent
            spacing: Theming.spacingLg
            opacity: 0.0

            FadeAnim {
                id: statsAnim

                target: statsRow
                delayBase: 240
            }

            Repeater {
                model: [
                    {
                        "icon": "humidity_mid",
                        "label": "Humidity",
                        "value": root.humidityValue,
                        "text": root.humidityText
                    },
                    {
                        "icon": "cloud",
                        "label": "Clouds",
                        "value": root.cloudValue,
                        "text": root.cloudText
                    },
                    {
                        "icon": "air",
                        "label": "Wind",
                        "value": root.windValue,
                        "text": root.windText
                    },
                    {
                        "icon": "water_drop",
                        "label": "Precip",
                        "value": root.precipValue,
                        "text": root.precipText
                    }
                ]

                delegate: ColumnLayout {
                    id: statRing

                    required property var modelData

                    spacing: Theming.spacingSm

                    MatusCircularProgress {
                        Layout.alignment: Qt.AlignHCenter
                        value: statRing.modelData.value
                        revealActive: root.isOpen
                        revealDelay: 280
                        size: root.statRingSize
                        thickness: Math.max(5, Math.round(4 * Theming.paddingMultiplier))
                        indicatorColor: Theming.primaryContainerOn
                        trackColor: Theming.withAlpha(Theming.primaryContainerOn, 0.18)
                        showStopIndicator: false
                        iconName: statRing.modelData.icon
                        iconColor: Theming.primaryContainerOn
                    }

                    // Metric value under the ring
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: statRing.modelData.text
                        color: Theming.primaryContainerOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesDemiBold
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: statRing.modelData.label
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.55)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallie
                        font.variableAxes: Theming.fontAxesMedium
                    }
                }
            }
        }

        // Left: big typography stack
        ColumnLayout {
            anchors.left: parent.left
            anchors.right: statsRow.left
            anchors.rightMargin: Theming.spacingLg
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            // Greeting kicker
            Text {
                id: greetingText

                text: root.greeting
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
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
                font.pixelSize: Theming.fontSizeLarger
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

            // Feels like + condition
            Text {
                id: feelsText

                text: (MatusWeatherService.description || "").toLowerCase() + " · feels " + (MatusWeatherService.feelsLike !== "" ? MatusWeatherService.feelsLike : "--")
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.6)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesMedium
                elide: Text.ElideRight
                Layout.fillWidth: true
                opacity: 0.0

                transform: Translate {
                    id: feelsTranslate

                    x: -Math.round(16 * Theming.paddingMultiplier)
                }

                SlideAnim {
                    id: feelsAnim

                    target: feelsText
                    slide: feelsTranslate
                    offset: -Math.round(16 * Theming.paddingMultiplier)
                    delayBase: 180
                }
            }
        }

        // Right: M3 shape cluster with weather icon
        Item {
            id: iconSlot

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: root.heroIconSize + Math.round(28 * Theming.paddingMultiplier)
            implicitHeight: root.heroIconSize + Math.round(28 * Theming.paddingMultiplier)

            MaterialShape {
                id: accentTop

                anchors.top: parent.top
                anchors.right: parent.right
                implicitSize: Math.round(24 * Theming.paddingMultiplier)
                shape: root.accentShape1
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
                implicitSize: Math.round(20 * Theming.paddingMultiplier)
                shape: root.accentShape2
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

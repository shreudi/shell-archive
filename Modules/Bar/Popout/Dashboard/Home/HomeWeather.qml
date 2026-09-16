pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Dashboard weather card content (Material 3 Expressive / Pixel Weather design):
// Dynamic atmospheric weather background (stars at night, drifting dual-layer
// clouds, rain drops, floating snowflakes, thunderstorm flash) with an expressive
// morphing M3 shape condition badge on the right, top header chips (location &
// feels-like), big bold Google Sans Flex temperature, and bottom ambient metric
// capsules.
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
    readonly property color skyGradientTop: {
        if (root.weatherEffect === "thunderstorm")
            return Theming.withAlpha("#181428", 0.45);
        if (root.weatherEffect === "snow")
            return Theming.withAlpha("#16283e", 0.35);
        if (root.weatherEffect === "rain")
            return Theming.withAlpha("#102032", 0.4);
        if (root.weatherEffect === "fog")
            return Theming.withAlpha("#242d38", 0.35);
        if (root.isNight)
            return Theming.withAlpha("#0a1128", 0.45);
        return Theming.withAlpha(Theming.primary, 0.08);
    }
    readonly property color skyGradientBottom: {
        if (root.weatherEffect === "thunderstorm")
            return Theming.withAlpha("#2a2038", 0.25);
        if (root.weatherEffect === "snow")
            return Theming.withAlpha("#223c58", 0.2);
        if (root.weatherEffect === "rain")
            return Theming.withAlpha("#1a2b40", 0.2);
        if (root.weatherEffect === "fog")
            return Theming.withAlpha("#1c222b", 0.2);
        if (root.isNight)
            return Theming.withAlpha("#161a3c", 0.25);
        return "transparent";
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

    // Dynamic weather artwork layer, masked to the card's rounded corners
    Item {
        id: dynamicArtwork

        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: cardMask
            maskSpreadAtMin: 1.0
            maskThresholdMin: 0.5
        }

        // Invisible rounded-rect mask source
        Rectangle {
            id: cardMask

            anchors.fill: parent
            radius: Theming.radiusLg
            visible: false
            layer.enabled: true
            layer.smooth: true
        }

        // Atmospheric sky gradient tint
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: root.skyGradientTop
                }
                GradientStop {
                    position: 1.0
                    color: root.skyGradientBottom
                }
            }
        }

        // Night stars effect — twinkling stars across the night sky
        Item {
            id: starsLayer

            anchors.fill: parent
            visible: root.isNight && (root.weatherEffect === "clear" || root.weatherEffect === "clouds" || root.weatherEffect === "fog")
            opacity: root.weatherEffect === "clear" ? 1.0 : 0.5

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
                    color: "#FFFFFF"
                    opacity: 0.3 + ((index * 19) % 50) / 100.0

                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: root.isOpen && starsLayer.visible

                        NumberAnimation {
                            to: 0.15
                            duration: 1200 + (star.index * 230) % 1800
                            easing.type: Easing.InOutSine
                        }
                        NumberAnimation {
                            to: 0.9
                            duration: 1000 + (star.index * 310) % 1600
                            easing.type: Easing.InOutSine
                        }
                    }
                }
            }
        }

        // Drifting clouds layer — dual layer soft cloud shapes
        Item {
            id: cloudsLayer

            anchors.fill: parent
            visible: ["clouds", "rain", "snow", "thunderstorm", "fog"].includes(root.weatherEffect)

            // Slower background clouds
            Repeater {
                model: 3

                delegate: Rectangle {
                    id: bgCloud

                    required property int index

                    readonly property real cloudWidth: parent.width * 0.65
                    readonly property real cloudHeight: Math.round(50 * Theming.paddingMultiplier)
                    readonly property bool fromRight: index % 2 !== 0

                    y: Math.round((6 + index * 26) * Theming.paddingMultiplier)
                    width: cloudWidth
                    height: cloudHeight
                    radius: height / 2
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.07)

                    NumberAnimation on x {
                        from: bgCloud.fromRight ? parent.width + 50 * Theming.paddingMultiplier : -bgCloud.cloudWidth - 50 * Theming.paddingMultiplier
                        to: bgCloud.fromRight ? -bgCloud.cloudWidth - 50 * Theming.paddingMultiplier : parent.width + 50 * Theming.paddingMultiplier
                        duration: 36000 + bgCloud.index * 8000
                        loops: Animation.Infinite
                        running: root.isOpen && cloudsLayer.visible
                    }
                }
            }

            // Faster foreground clouds
            Repeater {
                model: 3

                delegate: Rectangle {
                    id: fgCloud

                    required property int index

                    readonly property real cloudWidth: parent.width * 0.45
                    readonly property real cloudHeight: Math.round(36 * Theming.paddingMultiplier)
                    readonly property bool fromRight: index % 2 === 0

                    y: Math.round((32 + index * 22) * Theming.paddingMultiplier)
                    width: cloudWidth
                    height: cloudHeight
                    radius: height / 2
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.11)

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

        // Falling rain drops layer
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
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.28)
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

        // Drifting snowflakes layer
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
                    color: "#FFFFFF"
                    opacity: 0.55 + (index % 4) * 0.12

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

        // Thunderstorm lightning flash
        Rectangle {
            id: lightningFlash

            anchors.fill: parent
            color: "#FFFFFF"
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
                    to: 0.25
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
                    to: 0.4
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

    // Main layout container: top header row + hero body row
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

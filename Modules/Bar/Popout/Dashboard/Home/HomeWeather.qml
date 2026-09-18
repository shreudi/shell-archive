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
// ambient metric capsules. The atmospheric particle artwork lives in the
// Weather view's WeatherHero — this card is content-only, relying on its
// parent Rectangle's primaryContainer bg.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Layout & Geometry ---
    readonly property int cardMargin: Math.round(14 * Theming.paddingMultiplier)
    readonly property int heroIconSize: Math.round(76 * Theming.paddingMultiplier)

    // Material 3 Expressive shape preset mapped to weather condition
    readonly property var heroShapePreset: {
        switch (MatusWeatherService.weatherEffect) {
        case "clear":
            return MatusWeatherService.isDay ? MaterialShape.Shape.Cookie12Sided : MaterialShape.Shape.Cookie9Sided;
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
        locTextAnim.reset();
        statusPillAnim.reset();
        tempAnim.reset();
        descAnim.reset();
        metricsAnim.reset();
    }

    function startEntrance() {
        shapeAnim.start();
        locTextAnim.start();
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

        // Top bar: Location chip (left) + Feels-like status capsule (right)
        RowLayout {
            Layout.fillWidth: true

            // Location pill
            Text {
                id: locText

                text: MatusWeatherService.location !== "" ? MatusWeatherService.location : "Local"
                color: Theming.primaryContainerOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeLarger
                font.variableAxes: Theming.fontAxesDemiBold
                elide: Text.ElideRight
                Layout.maximumWidth: Math.round(110 * Theming.paddingMultiplier)

                transform: Translate {
                    id: locTranslate

                    x: -Math.round(24 * Theming.paddingMultiplier)
                }

                SlideAnim {
                    id: locTextAnim

                    target: locText
                    slide: locTranslate
                    offset: -Math.round(24 * Theming.paddingMultiplier)
                    delayBase: 60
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
                        font.pixelSize: Theming.iconSizeSm
                        opacity: 0.8
                    }

                    Text {
                        text: "Feels " + (MatusWeatherService.feelsLike !== "" ? MatusWeatherService.feelsLike : MatusWeatherService.temperature)
                        color: Theming.primaryContainerOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallie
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

                    text: MatusWeatherService.loading ? "--" : MatusWeatherService.temperature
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

                    text: MatusWeatherService.description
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
                            text: MatusWeatherService.windSpeed !== "" ? MatusWeatherService.windSpeed : "--"
                            color: Theming.primaryContainerOn
                            opacity: 0.75
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallie
                            font.variableAxes: Theming.fontAxesRegular
                        }
                    }

                    // Divider dot
                    Rectangle {
                        implicitWidth: Math.round(3 * Theming.paddingMultiplier)
                        implicitHeight: width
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
                            text: MatusWeatherService.humidity !== "" ? MatusWeatherService.humidity : "--"
                            color: Theming.primaryContainerOn
                            opacity: 0.75
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallie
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
                    text: MatusWeatherService.iconName
                    fill: 1
                    color: Theming.primaryOn
                    font.pixelSize: Math.round(root.heroIconSize * 0.46)
                }
            }
        }
    }
}

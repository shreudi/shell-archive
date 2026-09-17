pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Weekly forecast: 7 equal-width day cards. The "Today" card reads as an M3 pill highlight.
ColumnLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Functions ---
    function resetEntrance() {
        dailyAnim.reset();
    }

    function startEntrance() {
        dailyAnim.start();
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

    spacing: Theming.spacingSm

    FadeAnim {
        id: dailyAnim

        target: root
        delayBase: 280
    }

    // Empty-state hint while no forecast data has arrived
    Text {
        visible: MatusWeatherService.dailyForecast.length === 0
        text: MatusWeatherService.loading ? "Loading forecast…" : "Forecast unavailable"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.round(100 * Theming.paddingMultiplier)
        spacing: Theming.spacingSm

        Repeater {
            model: MatusWeatherService.dailyForecast

            delegate: Rectangle {
                id: dayCard

                required property var modelData
                required property int index

                readonly property bool isToday: index === 0

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theming.radiusMd
                color: dayCard.isToday ? Theming.primaryContainer : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

                transform: Translate {
                    id: cardTranslate
                }

                SlideAnim {
                    id: cardAnim

                    target: dayCard
                    slide: cardTranslate
                    offset: Math.round(14 * Theming.paddingMultiplier)
                    delayBase: 280 + dayCard.index * 35
                }

                Connections {
                    function onIsOpenChanged() {
                        if (root.isOpen) {
                            cardAnim.reset();
                            Qt.callLater(cardAnim.start);
                        }
                    }

                    target: root
                }

                // Day label / icon / high-low stacked, centered in card
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: dayCard.modelData.label
                        color: dayCard.isToday ? Theming.primary : Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: dayCard.isToday ? Theming.fontAxesBold : Theming.fontAxesMedium
                    }

                    MatusIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: dayCard.modelData.icon
                        fill: 1
                        color: dayCard.isToday ? Theming.primary : Theming.surfaceOn
                        font.pixelSize: Theming.iconSizeXXl
                    }

                    // High / Low
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Theming.spacingSm

                        Text {
                            text: dayCard.modelData.high
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmaller
                            font.variableAxes: Theming.fontAxesBold
                        }

                        Text {
                            text: dayCard.modelData.low
                            color: Theming.withAlpha(Theming.surfaceVariantOn, 0.45)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmaller
                            font.variableAxes: Theming.fontAxesRegular
                        }
                    }
                }
            }
        }
    }
}

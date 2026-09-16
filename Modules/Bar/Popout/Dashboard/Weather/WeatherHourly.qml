pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Hourly forecast strip: horizontally flickable cards with day/night-aware
// icons. The "Now" card reads as an M3 pill highlight.
ColumnLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Functions ---
    function resetEntrance() {
        hourlyAnim.reset();
    }

    function startEntrance() {
        hourlyAnim.start();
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
        id: hourlyAnim

        target: root
        delayBase: 240
    }

    MatusFadeFlickable {
        Layout.fillWidth: true
        implicitHeight: hourlyRow.implicitHeight
        contentWidth: hourlyRow.implicitWidth
        clip: true
        flickableDirection: Flickable.HorizontalFlick

        RowLayout {
            id: hourlyRow

            spacing: Theming.spacingSm

            Repeater {
                model: MatusWeatherService.hourlyForecast

                delegate: Rectangle {
                    id: hourCell

                    required property var modelData
                    required property int index

                    readonly property bool isNow: index === 0
                    readonly property bool hourIsNight: modelData.isDay !== undefined ? !modelData.isDay : false

                    implicitWidth: Math.round(64 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(104 * Theming.paddingMultiplier)
                    radius: Theming.radiusMd
                    color: hourCell.isNow ? Theming.primaryContainer : hourCell.hourIsNight ? Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency * 0.8) : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
                    opacity: 0.0

                    Component.onCompleted: {
                        if (root.isOpen) {
                            cardAnim.reset();
                            Qt.callLater(cardAnim.start);
                        }
                    }

                    transform: Translate {
                        id: cardTranslate

                        x: Math.round(12 * Theming.paddingMultiplier)
                    }

                    SlideAnim {
                        id: cardAnim

                        target: hourCell
                        slide: cardTranslate
                        offset: Math.round(12 * Theming.paddingMultiplier)
                        delayBase: 240 + Math.min(hourCell.index, 8) * 30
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

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Theming.spacingSm

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: hourCell.isNow ? "Now" : hourCell.modelData.time
                            color: hourCell.isNow ? Theming.primary : Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: hourCell.isNow ? Theming.fontAxesBold : Theming.fontAxesRegular
                        }

                        MatusIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: hourCell.modelData.icon
                            fill: 1
                            color: hourCell.isNow ? Theming.primary : Theming.surfaceOn
                            font.pixelSize: Theming.iconSizeXXl
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: hourCell.modelData.temp
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesDemiBold
                        }

                        // RowLayout {
                        //     Layout.alignment: Qt.AlignHCenter
                        //     spacing: Math.round(2 * Theming.spacingMultiplier)
                        //     visible: hourCell.modelData.precipProb !== "0%"

                        //     MatusIcon {
                        //         text: "water_drop"
                        //         color: Theming.withAlpha(Theming.primary, 0.7)
                        //         font.pixelSize: Theming.fontSizeSmaller
                        //     }

                        //     Text {
                        //         text: hourCell.modelData.precipProb
                        //         color: Theming.withAlpha(Theming.primary, 0.75)
                        //         font.family: Theming.fontFamily
                        //         font.pixelSize: Theming.fontSizeSmaller
                        //         font.variableAxes: Theming.fontAxesMedium
                        //     }
                        // }
                    }
                }
            }
        }
    }
}

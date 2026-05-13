import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core
import qs.Services

Column {
    id: root

    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Night Light"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true
    }

    Rectangle {
        width: parent.width
        height: 48
        radius: Theming.radius
        color: Theming.surfaceContainerHigh
        border.color: Theming.outlineVariant
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            spacing: Theming.spacingMd

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                width: 32
                height: 32
                radius: 16
                color: MatusNightLightService.nightLightEnabled ? Theming.primaryContainer : Theming.surfaceContainerHighest

                Text {
                    anchors.centerIn: parent
                    text: MatusNightLightService.nightLightEnabled ? "nights_stay" : "light_mode"
                    color: MatusNightLightService.nightLightEnabled ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: 16
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 1

                Text {
                    text: "Night Light"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSize
                    font.bold: true
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Text {
                    text: MatusNightLightService.available ? (MatusNightLightService.nightLightEnabled ? MatusNightLightService.currentTemp + "K" : "Disabled") : "Hyprsunset not found"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                width: 44
                height: 24
                radius: 12
                color: MatusNightLightService.nightLightEnabled ? Theming.primary : Theming.outlineVariant

                Rectangle {
                    width: 18
                    height: 18
                    radius: 9
                    anchors.verticalCenter: parent.verticalCenter
                    x: MatusNightLightService.nightLightEnabled ? (parent.width - width - 3) : 3
                    color: MatusNightLightService.nightLightEnabled ? Theming.primaryOn : Theming.surfaceOn

                    Behavior on x {
                        NumberAnimation {
                            duration: 120
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: MatusNightLightService.toggle()
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            z: -1
            onClicked: MatusNightLightService.toggle()
        }
    }

    MatusSliderRow {
        id: nightTempSlider

        width: parent.width
        title: "Night Temperature"
        iconName: "nights_stay"
        value: MatusConfig.nightLightNightTemp
        minValue: 2500
        maxValue: 6500
        sliderEnabled: MatusNightLightService.available
        active: MatusNightLightService.nightLightEnabled
        unit: "K"
        defaultValue: MatusConfig.defaults.nightLightNightTemp
        onSliderValueChanged: function(v) {
            MatusConfig.nightLightNightTemp = v;
            MatusNightLightService.applySettings();
        }
        onResetClicked: {
            MatusConfig.nightLightNightTemp = MatusConfig.defaults.nightLightNightTemp;
            nightTempSlider.value = Qt.binding(function() {
                return MatusConfig.nightLightNightTemp;
            });
            MatusNightLightService.applySettings();
            MatusLogger.log("Set", "Reset night temperature to " + MatusConfig.defaults.nightLightNightTemp + "K");
        }
    }

    MatusSliderRow {
        id: dayTempSlider

        width: parent.width
        title: "Day Temperature"
        iconName: "light_mode"
        value: MatusConfig.nightLightDayTemp
        minValue: 2500
        maxValue: 6500
        sliderEnabled: MatusNightLightService.available
        active: MatusNightLightService.nightLightEnabled
        unit: "K"
        defaultValue: MatusConfig.defaults.nightLightDayTemp
        onSliderValueChanged: function(v) {
            MatusConfig.nightLightDayTemp = v;
            MatusNightLightService.applySettings();
        }
        onResetClicked: {
            MatusConfig.nightLightDayTemp = MatusConfig.defaults.nightLightDayTemp;
            dayTempSlider.value = Qt.binding(function() {
                return MatusConfig.nightLightDayTemp;
            });
            MatusNightLightService.applySettings();
            MatusLogger.log("Set", "Reset day temperature to " + MatusConfig.defaults.nightLightDayTemp + "K");
        }
    }

    Rectangle {
        width: parent.width
        height: 48
        radius: Theming.radius
        color: Theming.surfaceContainerHigh
        border.color: Theming.outlineVariant
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            spacing: Theming.spacingMd

            Text {
                text: "dark_mode"
                color: Theming.primary
                font.family: Theming.fontFamilyIcon
                font.pixelSize: 16
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: "Night starts"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 80
                height: 28
                radius: Theming.radiusSm
                color: Theming.surfaceContainerHighest
                border.color: Theming.outlineVariant
                border.width: 1

                TextInput {
                    id: nightTimeInput

                    anchors.fill: parent
                    anchors.leftMargin: Theming.spacingSm
                    anchors.rightMargin: Theming.spacingSm
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    clip: true
                    text: MatusConfig.nightLightNightTime
                    validator: RegularExpressionValidator {
                        regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
                    }
                    onAccepted: {
                        if (acceptableInput) {
                            MatusConfig.nightLightNightTime = text.trim();
                            MatusNightLightService.applySettings();
                        }
                    }
                    onActiveFocusChanged: {
                        if (!activeFocus && !acceptableInput) {
                            text = Qt.binding(function() {
                                return MatusConfig.nightLightNightTime;
                            });
                        }
                    }
                }
            }

            MatusResetButton {
                Layout.alignment: Qt.AlignVCenter
                isModified: MatusConfig.nightLightNightTime !== MatusConfig.defaults.nightLightNightTime
                onClicked: {
                    MatusConfig.nightLightNightTime = MatusConfig.defaults.nightLightNightTime;
                    nightTimeInput.text = Qt.binding(function() {
                        return MatusConfig.nightLightNightTime;
                    });
                    MatusNightLightService.applySettings();
                    MatusLogger.log("Set", "Reset night time to " + MatusConfig.defaults.nightLightNightTime);
                }
            }
        }
    }

    Rectangle {
        width: parent.width
        height: 48
        radius: Theming.radius
        color: Theming.surfaceContainerHigh
        border.color: Theming.outlineVariant
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            spacing: Theming.spacingMd

            Text {
                text: "light_mode"
                color: Theming.primary
                font.family: Theming.fontFamilyIcon
                font.pixelSize: 16
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: "Day starts"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 80
                height: 28
                radius: Theming.radiusSm
                color: Theming.surfaceContainerHighest
                border.color: Theming.outlineVariant
                border.width: 1

                TextInput {
                    id: dayTimeInput

                    anchors.fill: parent
                    anchors.leftMargin: Theming.spacingSm
                    anchors.rightMargin: Theming.spacingSm
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    clip: true
                    text: MatusConfig.nightLightDayTime
                    validator: RegularExpressionValidator {
                        regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
                    }
                    onAccepted: {
                        if (acceptableInput) {
                            MatusConfig.nightLightDayTime = text.trim();
                            MatusNightLightService.applySettings();
                        }
                    }
                    onActiveFocusChanged: {
                        if (!activeFocus && !acceptableInput) {
                            text = Qt.binding(function() {
                                return MatusConfig.nightLightDayTime;
                            });
                        }
                    }
                }
            }

            MatusResetButton {
                Layout.alignment: Qt.AlignVCenter
                isModified: MatusConfig.nightLightDayTime !== MatusConfig.defaults.nightLightDayTime
                onClicked: {
                    MatusConfig.nightLightDayTime = MatusConfig.defaults.nightLightDayTime;
                    dayTimeInput.text = Qt.binding(function() {
                        return MatusConfig.nightLightDayTime;
                    });
                    MatusNightLightService.applySettings();
                    MatusLogger.log("Set", "Reset day time to " + MatusConfig.defaults.nightLightDayTime);
                }
            }
        }
    }
}

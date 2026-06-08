import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components

Column {
    id: root

    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Night Light"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }

    MatusSettingsRow {
        iconName: "bedtime_off"
        iconActiveName: "bedtime"
        title: "Night Light"
        subtitle: MatusNightLightService.available ? (MatusNightLightService.nightLightEnabled ? MatusNightLightService.currentTemp + "K" : "Disabled") : "Hyprsunset not found"
        active: MatusNightLightService.nightLightEnabled

        MatusToggleSwitch {
            checked: MatusNightLightService.nightLightEnabled
            onToggled: MatusNightLightService.toggle()
        }
    }

    MatusSettingsRow {
        visible: MatusNightLightService.nightLightEnabled && MatusNightLightService.currentMode === "day"
        iconName: "bedtime"
        title: "Enable Now"
        subtitle: MatusNightLightService.scheduleOverride ? "Returns at next scheduled night" : "Apply night temperature now"
        active: MatusNightLightService.scheduleOverride

        MatusToggleSwitch {
            checked: MatusNightLightService.scheduleOverride
            onToggled: MatusNightLightService.scheduleOverride ? MatusNightLightService.clearOverride() : MatusNightLightService.enableNow()
        }
    }

    MatusSliderRow {
        id: nightTempSlider

        width: parent.width
        mode: MatusSliderRow.Mode.Title
        title: "Night Temperature"
        iconName: "bedtime"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.nightLightNightTemp
        minValue: 2500
        maxValue: 6500
        sliderEnabled: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        active: MatusNightLightService.nightLightEnabled
        unit: "K"
        defaultValue: MatusConfig.defaults.nightLightNightTemp
        updateOnRelease: true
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
        mode: MatusSliderRow.Mode.Title
        title: "Day Temperature"
        iconName: "light_mode"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.nightLightDayTemp
        minValue: 2500
        maxValue: 6500
        sliderEnabled: MatusNightLightService.available && MatusNightLightService.nightLightEnabled
        active: MatusNightLightService.nightLightEnabled
        unit: "K"
        defaultValue: MatusConfig.defaults.nightLightDayTemp
        updateOnRelease: true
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

    MatusSettingsRow {
        iconName: ""
        title: "Night Starts At"
        showIconCircle: false
        enabled: MatusNightLightService.nightLightEnabled
        opacity: MatusNightLightService.nightLightEnabled ? 1 : Theming.opacityDisabled

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 80
            height: Theming.rowHeightSlim
            radius: Theming.radiusSm
            color: Theming.surfaceContainerHighest
            // Outline borders not needed — spacious layout provides clear input boundary
            border.color: Theming.primary
            border.width: nightTimeInput.activeFocus ? 2 : 0

            TextInput {
                id: nightTimeInput

                enabled: MatusNightLightService.nightLightEnabled
                anchors.fill: parent
                anchors.leftMargin: Theming.spacingSm
                anchors.rightMargin: Theming.spacingSm
                anchors.verticalCenter: parent.verticalCenter
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: Theming.fontWeightDemiBold
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                clip: true
                text: MatusConfig.nightLightNightTime
                onAccepted: {
                    if (acceptableInput) {
                        MatusConfig.nightLightNightTime = text.trim();
                        MatusNightLightService.applySettings();
                    }
                }
                onActiveFocusChanged: {
                    if (!activeFocus && !acceptableInput)
                        text = Qt.binding(function() {
                        return MatusConfig.nightLightNightTime;
                    });
                }

                validator: RegularExpressionValidator {
                    regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
                }
            }
        }

        MatusResetButton {
            Layout.alignment: Qt.AlignVCenter
            isModified: MatusConfig.nightLightNightTime !== MatusConfig.defaults.nightLightNightTime
            enabled: MatusNightLightService.nightLightEnabled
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

    MatusSettingsRow {
        iconName: ""
        title: "Day Starts At"
        showIconCircle: false
        enabled: MatusNightLightService.nightLightEnabled
        opacity: MatusNightLightService.nightLightEnabled ? 1 : Theming.opacityDisabled

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 80
            height: Theming.rowHeightSlim
            radius: Theming.radiusSm
            color: Theming.surfaceContainerHighest
            // Outline borders not needed — spacious layout provides clear input boundary
            border.color: Theming.primary
            border.width: dayTimeInput.activeFocus ? 2 : 0

            TextInput {
                id: dayTimeInput

                enabled: MatusNightLightService.nightLightEnabled
                anchors.fill: parent
                anchors.leftMargin: Theming.spacingSm
                anchors.rightMargin: Theming.spacingSm
                anchors.verticalCenter: parent.verticalCenter
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: Theming.fontWeightDemiBold
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                clip: true
                text: MatusConfig.nightLightDayTime
                onAccepted: {
                    if (acceptableInput) {
                        MatusConfig.nightLightDayTime = text.trim();
                        MatusNightLightService.applySettings();
                    }
                }
                onActiveFocusChanged: {
                    if (!activeFocus && !acceptableInput)
                        text = Qt.binding(function() {
                        return MatusConfig.nightLightDayTime;
                    });
                }

                validator: RegularExpressionValidator {
                    regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
                }
            }
        }

        MatusResetButton {
            Layout.alignment: Qt.AlignVCenter
            isModified: MatusConfig.nightLightDayTime !== MatusConfig.defaults.nightLightDayTime
            enabled: MatusNightLightService.nightLightEnabled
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

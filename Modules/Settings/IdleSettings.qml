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
        text: "Idle Settings"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        font.bold: true
    }

    MatusSettingsRow {
        iconName: "lock"
        title: "Auto Lock"
        subtitle: MatusConfig.idleLockEnabled ? "After " + Math.round(MatusConfig.idleLockTimeout / 60) + " minutes idle" : "Disabled"
        active: MatusConfig.idleLockEnabled

        MatusToggleSwitch {
            checked: MatusConfig.idleLockEnabled
            onToggled: {
                MatusConfig.idleLockEnabled = !MatusConfig.idleLockEnabled;
                MatusLogger.log("Set", "Auto lock " + (MatusConfig.idleLockEnabled ? "enabled" : "disabled"));
            }
        }
    }

    MatusSliderRow {
        id: lockTimeoutSlider

        width: parent.width
        mode: MatusSliderRow.Mode.Title
        title: "Lock Timeout"
        iconName: "schedule"
        sliderVariant: MatusSlider.Variant.XXS
        value: Math.round(MatusConfig.idleLockTimeout / 60)
        minValue: 1
        maxValue: 30
        sliderEnabled: MatusConfig.idleLockEnabled
        active: MatusConfig.idleLockEnabled
        unit: "min"
        defaultValue: Math.round(MatusConfig.defaults.idleLockTimeout / 60)
        onSliderValueChanged: function(v) {
            MatusConfig.idleLockTimeout = v * 60;
            MatusLogger.log("Set", "Lock timeout set to " + v + " minutes");
        }
        onResetClicked: {
            MatusConfig.idleLockTimeout = MatusConfig.defaults.idleLockTimeout;
            lockTimeoutSlider.value = Qt.binding(function() {
                return Math.round(MatusConfig.idleLockTimeout / 60);
            });
            MatusLogger.log("Set", "Reset lock timeout to " + Math.round(MatusConfig.defaults.idleLockTimeout / 60) + " minutes");
        }
    }

    MatusSettingsRow {
        iconName: "bedtime"
        title: "Screen Off"
        subtitle: MatusConfig.idleScreenOffEnabled ? "After " + Math.round(MatusConfig.idleScreenOffTimeout / 60) + " minutes idle" : "Disabled"
        active: MatusConfig.idleScreenOffEnabled

        MatusToggleSwitch {
            checked: MatusConfig.idleScreenOffEnabled
            onToggled: {
                MatusConfig.idleScreenOffEnabled = !MatusConfig.idleScreenOffEnabled;
                MatusLogger.log("Set", "Screen off " + (MatusConfig.idleScreenOffEnabled ? "enabled" : "disabled"));
            }
        }
    }

    MatusSliderRow {
        id: screenOffTimeoutSlider

        width: parent.width
        mode: MatusSliderRow.Mode.Title
        title: "Screen Off Timeout"
        iconName: "schedule"
        sliderVariant: MatusSlider.Variant.XXS
        value: Math.round(MatusConfig.idleScreenOffTimeout / 60)
        minValue: 1
        maxValue: 30
        sliderEnabled: MatusConfig.idleScreenOffEnabled
        active: MatusConfig.idleScreenOffEnabled
        unit: "min"
        defaultValue: Math.round(MatusConfig.defaults.idleScreenOffTimeout / 60)
        onSliderValueChanged: function(v) {
            MatusConfig.idleScreenOffTimeout = v * 60;
            MatusLogger.log("Set", "Screen off timeout set to " + v + " minutes");
        }
        onResetClicked: {
            MatusConfig.idleScreenOffTimeout = MatusConfig.defaults.idleScreenOffTimeout;
            screenOffTimeoutSlider.value = Qt.binding(function() {
                return Math.round(MatusConfig.idleScreenOffTimeout / 60);
            });
            MatusLogger.log("Set", "Reset screen off timeout to " + Math.round(MatusConfig.defaults.idleScreenOffTimeout / 60) + " minutes");
        }
    }

    MatusSettingsRow {
        iconName: "power_settings_new"
        iconActiveName: "bedtime"
        title: "Auto Suspend"
        subtitle: MatusConfig.idleSuspendEnabled ? "After " + Math.round(MatusConfig.idleSuspendTimeout / 60) + " minutes idle" : "Disabled"
        active: MatusConfig.idleSuspendEnabled

        MatusToggleSwitch {
            checked: MatusConfig.idleSuspendEnabled
            onToggled: {
                MatusConfig.idleSuspendEnabled = !MatusConfig.idleSuspendEnabled;
                MatusLogger.log("Set", "Auto suspend " + (MatusConfig.idleSuspendEnabled ? "enabled" : "disabled"));
            }
        }
    }

    MatusSliderRow {
        id: suspendTimeoutSlider

        width: parent.width
        mode: MatusSliderRow.Mode.Title
        title: "Suspend Timeout"
        iconName: "schedule"
        sliderVariant: MatusSlider.Variant.XXS
        value: Math.round(MatusConfig.idleSuspendTimeout / 60)
        minValue: 1
        maxValue: 60
        sliderEnabled: MatusConfig.idleSuspendEnabled
        active: MatusConfig.idleSuspendEnabled
        unit: "min"
        defaultValue: Math.round(MatusConfig.defaults.idleSuspendTimeout / 60)
        onSliderValueChanged: function(v) {
            MatusConfig.idleSuspendTimeout = v * 60;
            MatusLogger.log("Set", "Suspend timeout set to " + v + " minutes");
        }
        onResetClicked: {
            MatusConfig.idleSuspendTimeout = MatusConfig.defaults.idleSuspendTimeout;
            suspendTimeoutSlider.value = Qt.binding(function() {
                return Math.round(MatusConfig.idleSuspendTimeout / 60);
            });
            MatusLogger.log("Set", "Reset suspend timeout to " + Math.round(MatusConfig.defaults.idleSuspendTimeout / 60) + " minutes");
        }
    }

    MatusSettingsRow {
        iconName: "lock_clock"
        title: "Lock Before Sleep"
        subtitle: MatusConfig.idleLockBeforeSleep ? "Locks screen on suspend and screen off" : "Disabled"
        active: MatusConfig.idleLockBeforeSleep

        MatusToggleSwitch {
            checked: MatusConfig.idleLockBeforeSleep
            onToggled: {
                MatusConfig.idleLockBeforeSleep = !MatusConfig.idleLockBeforeSleep;
                MatusLogger.log("Set", "Lock before sleep " + (MatusConfig.idleLockBeforeSleep ? "enabled" : "disabled"));
            }
        }
    }
}

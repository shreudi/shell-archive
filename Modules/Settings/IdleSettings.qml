import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Core
import qs.Services
import QtQuick
import QtQuick.Layouts

Column {
    id: root

    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Idle Settings"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }

    MatusSettingsRow {
        iconName: "lock"
        title: "Auto Lock"
        subtitle: MatusConfig.idleLockEnabled ? "After " + MatusConfig.idleLockTimeout + " seconds idle" : "Disabled"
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
        value: MatusConfig.idleLockTimeout
        minValue: 10
        maxValue: 3600
        sliderEnabled: MatusConfig.idleLockEnabled
        active: MatusConfig.idleLockEnabled
        unit: "s"
        updateOnRelease: true
        defaultValue: MatusConfig.defaults.idleLockTimeout
        onSliderValueChanged: function(v) {
            MatusConfig.idleLockTimeout = v;
            MatusLogger.log("Set", "Lock timeout set to " + v + " seconds");
        }
        onResetClicked: {
            MatusConfig.idleLockTimeout = MatusConfig.defaults.idleLockTimeout;
            lockTimeoutSlider.value = Qt.binding(function() {
                return MatusConfig.idleLockTimeout;
            });
            MatusLogger.log("Set", "Reset lock timeout to " + MatusConfig.defaults.idleLockTimeout + " seconds");
        }
    }

    MatusSettingsRow {
        iconName: "bedtime"
        title: "Screen Off"
        subtitle: MatusConfig.idleScreenOffEnabled ? "After " + MatusConfig.idleScreenOffTimeout + " seconds idle" : "Disabled"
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
        value: MatusConfig.idleScreenOffTimeout
        minValue: 10
        maxValue: 3600
        sliderEnabled: MatusConfig.idleScreenOffEnabled
        active: MatusConfig.idleScreenOffEnabled
        unit: "s"
        updateOnRelease: true
        defaultValue: MatusConfig.defaults.idleScreenOffTimeout
        onSliderValueChanged: function(v) {
            MatusConfig.idleScreenOffTimeout = v;
            MatusLogger.log("Set", "Screen off timeout set to " + v + " seconds");
        }
        onResetClicked: {
            MatusConfig.idleScreenOffTimeout = MatusConfig.defaults.idleScreenOffTimeout;
            screenOffTimeoutSlider.value = Qt.binding(function() {
                return MatusConfig.idleScreenOffTimeout;
            });
            MatusLogger.log("Set", "Reset screen off timeout to " + MatusConfig.defaults.idleScreenOffTimeout + " seconds");
        }
    }

    MatusSettingsRow {
        iconName: "power_settings_new"
        iconActiveName: "bedtime"
        title: "Auto Suspend"
        subtitle: MatusConfig.idleSuspendEnabled ? "After " + MatusConfig.idleSuspendTimeout + " seconds idle" : "Disabled"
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
        value: MatusConfig.idleSuspendTimeout
        minValue: 10
        maxValue: 3600
        sliderEnabled: MatusConfig.idleSuspendEnabled
        active: MatusConfig.idleSuspendEnabled
        unit: "s"
        updateOnRelease: true
        defaultValue: MatusConfig.defaults.idleSuspendTimeout
        onSliderValueChanged: function(v) {
            MatusConfig.idleSuspendTimeout = v;
            MatusLogger.log("Set", "Suspend timeout set to " + v + " seconds");
        }
        onResetClicked: {
            MatusConfig.idleSuspendTimeout = MatusConfig.defaults.idleSuspendTimeout;
            suspendTimeoutSlider.value = Qt.binding(function() {
                return MatusConfig.idleSuspendTimeout;
            });
            MatusLogger.log("Set", "Reset suspend timeout to " + MatusConfig.defaults.idleSuspendTimeout + " seconds");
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

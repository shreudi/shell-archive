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
        title: "Lock Before Sleep"
        subtitle: MatusConfig.idleLockBeforeSleep ? "Locks screen on suspend" : "Disabled"
        active: MatusConfig.idleLockBeforeSleep

        MatusToggleSwitch {
            checked: MatusConfig.idleLockBeforeSleep
            onToggled: {
                MatusConfig.idleLockBeforeSleep = !MatusConfig.idleLockBeforeSleep;
                MatusLogger.log("Set", "Lock before sleep " + (MatusConfig.idleLockBeforeSleep ? "enabled" : "disabled"));
            }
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
        maxValue: 30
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

}

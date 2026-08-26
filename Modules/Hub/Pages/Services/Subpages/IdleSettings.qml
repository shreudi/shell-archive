import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Idle Settings"
    isSubPage: true

    // Lock Section
    HubSectionHeader {
        first: true
        text: "Lock Settings"
    }

    MatusConnectedToggleRow {
        first: true
        last: false
        iconName: "lock"
        title: "Auto Lock"
        subtitle: MatusConfig.idleLockEnabled ? "After " + MatusConfig.idleLockTimeout + " seconds idle" : "Disabled"
        active: MatusConfig.idleLockEnabled
        checked: MatusConfig.idleLockEnabled
        onToggled: {
            MatusConfig.idleLockEnabled = !MatusConfig.idleLockEnabled;
            MatusLogger.log("Set", "Auto lock " + (MatusConfig.idleLockEnabled ? "enabled" : "disabled"));
        }
    }

    MatusConnectedStepperRow {
        first: false
        last: false
        title: "Lock Timeout"
        iconName: "schedule"
        value: MatusConfig.idleLockTimeout
        from: 10
        to: 3600
        stepSize: 30
        suffix: "s"
        enabled: MatusConfig.idleLockEnabled
        active: MatusConfig.idleLockEnabled
        onValueModified: function (v) {
            MatusConfig.idleLockTimeout = v;
            MatusLogger.log("Set", "Lock timeout set to " + v + " seconds");
        }
    }

    MatusConnectedToggleRow {
        first: false
        last: true
        iconName: "lock_clock"
        title: "Lock Before Sleep"
        subtitle: MatusConfig.idleLockBeforeSleep ? "Locks screen on suspend and screen off" : "Disabled"
        active: MatusConfig.idleLockBeforeSleep
        checked: MatusConfig.idleLockBeforeSleep
        onToggled: {
            MatusConfig.idleLockBeforeSleep = !MatusConfig.idleLockBeforeSleep;
            MatusLogger.log("Set", "Lock before sleep " + (MatusConfig.idleLockBeforeSleep ? "enabled" : "disabled"));
        }
    }

    // Screen Off Section
    HubSectionHeader {
        first: false
        text: "Screen Off Settings"
    }

    MatusConnectedToggleRow {
        first: true
        last: false
        iconName: "bedtime"
        title: "Screen Off"
        subtitle: MatusConfig.idleScreenOffEnabled ? "After " + MatusConfig.idleScreenOffTimeout + " seconds idle" : "Disabled"
        active: MatusConfig.idleScreenOffEnabled
        checked: MatusConfig.idleScreenOffEnabled
        onToggled: {
            MatusConfig.idleScreenOffEnabled = !MatusConfig.idleScreenOffEnabled;
            MatusLogger.log("Set", "Screen off " + (MatusConfig.idleScreenOffEnabled ? "enabled" : "disabled"));
        }
    }

    MatusConnectedStepperRow {
        first: false
        last: true
        title: "Screen Off Timeout"
        iconName: "schedule"
        value: MatusConfig.idleScreenOffTimeout
        from: 10
        to: 3600
        stepSize: 30
        suffix: "s"
        enabled: MatusConfig.idleScreenOffEnabled
        active: MatusConfig.idleScreenOffEnabled
        onValueModified: function (v) {
            MatusConfig.idleScreenOffTimeout = v;
            MatusLogger.log("Set", "Screen off timeout set to " + v + " seconds");
        }
    }

    // Suspend Section
    HubSectionHeader {
        first: false
        text: "Suspend Settings"
    }

    MatusConnectedToggleRow {
        first: true
        last: false
        iconName: "power_settings_new"
        iconActiveName: "bedtime"
        title: "Auto Suspend"
        subtitle: MatusConfig.idleSuspendEnabled ? "After " + MatusConfig.idleSuspendTimeout + " seconds idle" : "Disabled"
        active: MatusConfig.idleSuspendEnabled
        checked: MatusConfig.idleSuspendEnabled
        onToggled: {
            MatusConfig.idleSuspendEnabled = !MatusConfig.idleSuspendEnabled;
            MatusLogger.log("Set", "Auto suspend " + (MatusConfig.idleSuspendEnabled ? "enabled" : "disabled"));
        }
    }

    MatusConnectedStepperRow {
        first: false
        last: true
        title: "Suspend Timeout"
        iconName: "schedule"
        value: MatusConfig.idleSuspendTimeout
        from: 10
        to: 3600
        stepSize: 30
        suffix: "s"
        enabled: MatusConfig.idleSuspendEnabled
        active: MatusConfig.idleSuspendEnabled
        onValueModified: function (v) {
            MatusConfig.idleSuspendTimeout = v;
            MatusLogger.log("Set", "Suspend timeout set to " + v + " seconds");
        }
    }
}

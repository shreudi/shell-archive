import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // Humanized idle durations for subtitles (e.g. 300 → "5 minutes")
    function formatIdleDuration(seconds) {
        if (seconds < 60)
            return seconds + " seconds"
        const minutes = Math.round(seconds / 60)
        return minutes + " minute" + (minutes === 1 ? "" : "s")
    }

    title: "Idle Settings"
    isSubPage: true

    // Lock Section
    HubSectionHeader {
        first: true
        text: "Lock Settings"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "lock"
        title: "Auto Lock"
        subtitle: MatusConfig.services.idle.lockEnabled ? "After " + root.formatIdleDuration(MatusConfig.services.idle.lockTimeout) + " idle" : "Disabled"
        active: MatusConfig.services.idle.lockEnabled
        checked: MatusConfig.services.idle.lockEnabled
        onToggled: {
            MatusConfig.services.idle.lockEnabled = !MatusConfig.services.idle.lockEnabled
            MatusLogger.log("Set", "Auto lock " + (MatusConfig.services.idle.lockEnabled ? "enabled" : "disabled"))
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Lock Timeout"
        iconName: "schedule"
        value: MatusConfig.services.idle.lockTimeout
        from: 10
        to: 3600
        stepSize: 10
        suffix: "s"
        enabled: MatusConfig.services.idle.lockEnabled
        active: MatusConfig.services.idle.lockEnabled
        onValueModified: function (v) {
            MatusConfig.services.idle.lockTimeout = v
            MatusLogger.log("Set", "Lock timeout set to " + v + " seconds")
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "lock_clock"
        title: "Lock Before Sleep"
        subtitle: MatusConfig.services.idle.lockBeforeSleep ? "Locks screen on suspend and screen off" : "Disabled"
        active: MatusConfig.services.idle.lockBeforeSleep
        checked: MatusConfig.services.idle.lockBeforeSleep
        onToggled: {
            MatusConfig.services.idle.lockBeforeSleep = !MatusConfig.services.idle.lockBeforeSleep
            MatusLogger.log("Set", "Lock before sleep " + (MatusConfig.services.idle.lockBeforeSleep ? "enabled" : "disabled"))
        }
    }

    // Screen Off Section
    HubSectionHeader {
        first: false
        text: "Screen Off Settings"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "bedtime"
        title: "Screen Off"
        subtitle: MatusConfig.services.idle.screenOffEnabled ? "After " + root.formatIdleDuration(MatusConfig.services.idle.screenOffTimeout) + " idle" : "Disabled"
        active: MatusConfig.services.idle.screenOffEnabled
        checked: MatusConfig.services.idle.screenOffEnabled
        onToggled: {
            MatusConfig.services.idle.screenOffEnabled = !MatusConfig.services.idle.screenOffEnabled
            MatusLogger.log("Set", "Screen off " + (MatusConfig.services.idle.screenOffEnabled ? "enabled" : "disabled"))
        }
    }

    MatusStepperRow {
        first: false
        last: true
        title: "Screen Off Timeout"
        iconName: "schedule"
        value: MatusConfig.services.idle.screenOffTimeout
        from: 10
        to: 3600
        stepSize: 10
        suffix: "s"
        enabled: MatusConfig.services.idle.screenOffEnabled
        active: MatusConfig.services.idle.screenOffEnabled
        onValueModified: function (v) {
            MatusConfig.services.idle.screenOffTimeout = v
            MatusLogger.log("Set", "Screen off timeout set to " + v + " seconds")
        }
    }

    // Suspend Section
    HubSectionHeader {
        first: false
        text: "Suspend Settings"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "power_settings_new"
        iconActiveName: "bedtime"
        title: "Auto Suspend"
        subtitle: MatusConfig.services.idle.suspendEnabled ? "After " + root.formatIdleDuration(MatusConfig.services.idle.suspendTimeout) + " idle" : "Disabled"
        active: MatusConfig.services.idle.suspendEnabled
        checked: MatusConfig.services.idle.suspendEnabled
        onToggled: {
            MatusConfig.services.idle.suspendEnabled = !MatusConfig.services.idle.suspendEnabled
            MatusLogger.log("Set", "Auto suspend " + (MatusConfig.services.idle.suspendEnabled ? "enabled" : "disabled"))
        }
    }

    MatusStepperRow {
        first: false
        last: true
        title: "Suspend Timeout"
        iconName: "schedule"
        value: MatusConfig.services.idle.suspendTimeout
        from: 10
        to: 3600
        stepSize: 10
        suffix: "s"
        enabled: MatusConfig.services.idle.suspendEnabled
        active: MatusConfig.services.idle.suspendEnabled
        onValueModified: function (v) {
            MatusConfig.services.idle.suspendTimeout = v
            MatusLogger.log("Set", "Suspend timeout set to " + v + " seconds")
        }
    }
}

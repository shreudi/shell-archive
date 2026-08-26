import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "System Monitor Settings"
    isSubPage: true

    MatusConnectedToggleRow {
        first: true
        last: false
        iconName: "memory"
        title: "CPU ring"
        active: MatusConfig.barMonitorShowCpu
        subtitle: MatusConfig.barMonitorShowCpu ? "Show the CPU usage ring on the bar" : "Hide the CPU usage ring"
        checked: MatusConfig.barMonitorShowCpu
        onToggled: {
            MatusConfig.barMonitorShowCpu = !MatusConfig.barMonitorShowCpu;
            MatusLogger.log("Set", "Monitor show CPU: " + MatusConfig.barMonitorShowCpu);
        }
    }

    MatusConnectedToggleRow {
        first: false
        last: false
        iconName: "memory_alt"
        title: "Memory ring"
        active: MatusConfig.barMonitorShowMemory
        subtitle: MatusConfig.barMonitorShowMemory ? "Show the memory usage ring on the bar" : "Hide the memory usage ring"
        checked: MatusConfig.barMonitorShowMemory
        onToggled: {
            MatusConfig.barMonitorShowMemory = !MatusConfig.barMonitorShowMemory;
            MatusLogger.log("Set", "Monitor show memory: " + MatusConfig.barMonitorShowMemory);
        }
    }

    MatusConnectedToggleRow {
        first: false
        last: false
        iconName: "thermostat"
        title: "Temperature ring"
        active: MatusConfig.barMonitorShowTemp
        subtitle: MatusConfig.barMonitorShowTemp ? "Show the CPU temperature ring on the bar" : "Hide the CPU temperature ring"
        checked: MatusConfig.barMonitorShowTemp
        onToggled: {
            MatusConfig.barMonitorShowTemp = !MatusConfig.barMonitorShowTemp;
            MatusLogger.log("Set", "Monitor show temperature: " + MatusConfig.barMonitorShowTemp);
        }
    }

    MatusConnectedToggleRow {
        first: false
        last: false
        iconName: "hard_drive"
        title: "Disk ring"
        active: MatusConfig.barMonitorShowDisk
        subtitle: MatusConfig.barMonitorShowDisk ? "Show the root disk usage ring on the bar" : "Hide the disk usage ring"
        checked: MatusConfig.barMonitorShowDisk
        onToggled: {
            MatusConfig.barMonitorShowDisk = !MatusConfig.barMonitorShowDisk;
            MatusLogger.log("Set", "Monitor show disk: " + MatusConfig.barMonitorShowDisk);
        }
    }

    MatusConnectedToggleRow {
        first: false
        last: false
        iconName: "percent"
        title: "Show percentage"
        active: MatusConfig.barMonitorShowValue
        subtitle: MatusConfig.barMonitorShowValue ? "Display usage % next to each ring" : "Show rings only"
        checked: MatusConfig.barMonitorShowValue
        onToggled: {
            MatusConfig.barMonitorShowValue = !MatusConfig.barMonitorShowValue;
            MatusLogger.log("Set", "Monitor show percentage: " + MatusConfig.barMonitorShowValue);
        }
    }

    MatusConnectedRow {
        first: false
        last: false
        interactive: false
        iconName: "palette"
        title: "Ring style"
        active: true
        subtitle: MatusConfig.barMonitorRingStyle === "filled" ? "Solid disc with a pie-slice fill" : "Gapped progress arcs with round caps"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Filled", "Outline"]
                currentIndex: MatusConfig.barMonitorRingStyle === "outline" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 0 ? "filled" : "outline";
                    MatusConfig.barMonitorRingStyle = style;
                    MatusLogger.log("Set", "Monitor ring style: " + style);
                }
            }
        ]
    }

    MatusConnectedStepperRow {
        first: false
        last: false
        title: "CPU warning threshold"
        subtitle: "CPU ring turns red above this usage"
        iconName: "warning"
        value: MatusConfig.barMonitorCpuWarningThreshold
        from: 50
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.barMonitorCpuWarningThreshold = newValue;
            MatusLogger.log("Set", "CPU warning threshold: " + newValue + "%");
        }
    }

    MatusConnectedStepperRow {
        first: false
        last: false
        title: "Memory warning threshold"
        subtitle: "Memory ring turns red above this usage"
        iconName: "warning"
        value: MatusConfig.barMonitorMemoryWarningThreshold
        from: 50
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.barMonitorMemoryWarningThreshold = newValue;
            MatusLogger.log("Set", "Memory warning threshold: " + newValue + "%");
        }
    }

    MatusConnectedStepperRow {
        first: false
        last: false
        title: "Temperature warning threshold"
        subtitle: "Temperature ring turns red above this CPU temp"
        iconName: "warning"
        value: MatusConfig.barMonitorTempWarningThreshold
        from: 50
        to: 110
        stepSize: 5
        suffix: "°"
        onValueModified: function (newValue) {
            MatusConfig.barMonitorTempWarningThreshold = newValue;
            MatusLogger.log("Set", "Temperature warning threshold: " + newValue + "°");
        }
    }

    MatusConnectedStepperRow {
        first: false
        last: true
        title: "Disk warning threshold"
        subtitle: "Disk ring turns red above this usage"
        iconName: "warning"
        value: MatusConfig.barMonitorDiskWarningThreshold
        from: 50
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.barMonitorDiskWarningThreshold = newValue;
            MatusLogger.log("Set", "Disk warning threshold: " + newValue + "%");
        }
    }
}

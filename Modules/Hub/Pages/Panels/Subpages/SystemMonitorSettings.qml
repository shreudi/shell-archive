import QtQuick
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    title: "System Monitor Settings"
    isSubPage: true

    HubSectionHeader {
        text: "Styling"
        first: true
    }

    MatusConnectedRow {
        first: true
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

    MatusToggleRow {
        first: false
        last: false
        iconName: "pill"
        title: "Pill background"
        active: MatusConfig.barMonitorPill
        subtitle: MatusConfig.barMonitorPill ? "Wrap the monitor in a compact pill" : "Show the monitor without a background"
        checked: MatusConfig.barMonitorPill
        onToggled: {
            MatusConfig.barMonitorPill = !MatusConfig.barMonitorPill;
            MatusLogger.log("Set", "Monitor pill background: " + MatusConfig.barMonitorPill);
        }
    }

    MatusToggleRow {
        first: false
        last: true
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

    HubSectionHeader {
        text: "Enabled Monitors"
        first: false
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "memory"
        title: "CPU Usage ring"
        active: MatusConfig.barMonitorShowCpu
        subtitle: MatusConfig.barMonitorShowCpu ? "Show the CPU usage ring on the bar" : "Hide the CPU usage ring"
        checked: MatusConfig.barMonitorShowCpu
        onToggled: {
            MatusConfig.barMonitorShowCpu = !MatusConfig.barMonitorShowCpu;
            MatusLogger.log("Set", "Monitor show CPU: " + MatusConfig.barMonitorShowCpu);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "thermostat"
        title: "CPU Temperature ring"
        active: MatusConfig.barMonitorShowTemp
        subtitle: MatusConfig.barMonitorShowTemp ? "Show the CPU temperature ring on the bar" : "Hide the CPU temperature ring"
        checked: MatusConfig.barMonitorShowTemp
        onToggled: {
            MatusConfig.barMonitorShowTemp = !MatusConfig.barMonitorShowTemp;
            MatusLogger.log("Set", "Monitor show temperature: " + MatusConfig.barMonitorShowTemp);
        }
    }

    MatusToggleRow {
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

    // GPU picker.
    MatusConnectedRow {
        visible: MatusGpuService.gpuCount > 0
        first: false
        last: false
        interactive: false
        iconName: "developer_board"
        title: "Monitored GPU"
        active: true
        subtitle: MatusGpuService.selectedGpu ? MatusGpuService.selectedGpu.name : ""

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                customWidth: Math.round(200 * Theming.paddingMultiplier)
                model: {
                    var items = [];
                    var list = MatusGpuService.gpuList;
                    for (var i = 0; i < list.length; i++)
                        items.push({
                            text: list[i].name
                        });
                    return items;
                }
                currentIndex: MatusGpuService.selectedIndex
                onSelected: function (index) {
                    MatusConfig.barMonitorGpuSelection = index;
                    MatusLogger.log("Set", "Monitored GPU: " + MatusGpuService.gpuList[index].name);
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "developer_board"
        title: "GPU Usage ring"
        active: MatusConfig.barMonitorShowGpu
        subtitle: MatusConfig.barMonitorShowGpu ? "Show the GPU usage ring on the bar" : "Hide the GPU usage ring"
        checked: MatusConfig.barMonitorShowGpu
        onToggled: {
            MatusConfig.barMonitorShowGpu = !MatusConfig.barMonitorShowGpu;
            MatusLogger.log("Set", "Monitor show GPU: " + MatusConfig.barMonitorShowGpu);
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "device_thermostat"
        title: "GPU Temperature ring"
        active: MatusConfig.barMonitorShowGpuTemp
        subtitle: MatusConfig.barMonitorShowGpuTemp ? "Show the GPU temperature ring on the bar" : "Hide the GPU temperature ring"
        checked: MatusConfig.barMonitorShowGpuTemp
        onToggled: {
            MatusConfig.barMonitorShowGpuTemp = !MatusConfig.barMonitorShowGpuTemp;
            MatusLogger.log("Set", "Monitor show GPU temperature: " + MatusConfig.barMonitorShowGpuTemp);
        }
    }

    HubSectionHeader {
        text: "Warning Thresholds"
        first: false
    }

    MatusStepperRow {
        first: true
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

    MatusStepperRow {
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

    MatusStepperRow {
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

    MatusStepperRow {
        first: false
        last: false
        title: "GPU warning threshold"
        subtitle: "GPU ring turns red above this usage"
        iconName: "warning"
        value: MatusConfig.barMonitorGpuWarningThreshold
        from: 50
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.barMonitorGpuWarningThreshold = newValue;
            MatusLogger.log("Set", "GPU warning threshold: " + newValue + "%");
        }
    }

    MatusStepperRow {
        first: false
        last: true
        title: "GPU temperature warning threshold"
        subtitle: "GPU temperature ring turns red above this temp"
        iconName: "warning"
        value: MatusConfig.barMonitorGpuTempWarningThreshold
        from: 50
        to: 110
        stepSize: 5
        suffix: "°"
        onValueModified: function (newValue) {
            MatusConfig.barMonitorGpuTempWarningThreshold = newValue;
            MatusLogger.log("Set", "GPU temperature warning threshold: " + newValue + "°");
        }
    }
}

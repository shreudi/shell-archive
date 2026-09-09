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
        subtitle: MatusConfig.bar.monitors.ringStyle === "filled" ? "Solid disc with a pie-slice fill" : "Gapped progress arcs with round caps"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Filled", "Outline"]
                currentIndex: MatusConfig.bar.monitors.ringStyle === "outline" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 0 ? "filled" : "outline";
                    MatusConfig.bar.monitors.ringStyle = style;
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
        active: MatusConfig.bar.monitors.pill
        subtitle: MatusConfig.bar.monitors.pill ? "Wrap the monitor in a compact pill" : "Show the monitor without a background"
        checked: MatusConfig.bar.monitors.pill
        onToggled: {
            MatusConfig.bar.monitors.pill = !MatusConfig.bar.monitors.pill;
            MatusLogger.log("Set", "Monitor pill background: " + MatusConfig.bar.monitors.pill);
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "percent"
        title: "Show percentage"
        active: MatusConfig.bar.monitors.showValue
        subtitle: MatusConfig.bar.monitors.showValue ? "Display usage % next to each ring" : "Show rings only"
        checked: MatusConfig.bar.monitors.showValue
        onToggled: {
            MatusConfig.bar.monitors.showValue = !MatusConfig.bar.monitors.showValue;
            MatusLogger.log("Set", "Monitor show percentage: " + MatusConfig.bar.monitors.showValue);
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
        active: MatusConfig.bar.monitors.showCpu
        subtitle: MatusConfig.bar.monitors.showCpu ? "Show the CPU usage ring on the bar" : "Hide the CPU usage ring"
        checked: MatusConfig.bar.monitors.showCpu
        onToggled: {
            MatusConfig.bar.monitors.showCpu = !MatusConfig.bar.monitors.showCpu;
            MatusLogger.log("Set", "Monitor show CPU: " + MatusConfig.bar.monitors.showCpu);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "thermostat"
        title: "CPU Temperature ring"
        active: MatusConfig.bar.monitors.showTemp
        subtitle: MatusConfig.bar.monitors.showTemp ? "Show the CPU temperature ring on the bar" : "Hide the CPU temperature ring"
        checked: MatusConfig.bar.monitors.showTemp
        onToggled: {
            MatusConfig.bar.monitors.showTemp = !MatusConfig.bar.monitors.showTemp;
            MatusLogger.log("Set", "Monitor show temperature: " + MatusConfig.bar.monitors.showTemp);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "memory_alt"
        title: "Memory ring"
        active: MatusConfig.bar.monitors.showMemory
        subtitle: MatusConfig.bar.monitors.showMemory ? "Show the memory usage ring on the bar" : "Hide the memory usage ring"
        checked: MatusConfig.bar.monitors.showMemory
        onToggled: {
            MatusConfig.bar.monitors.showMemory = !MatusConfig.bar.monitors.showMemory;
            MatusLogger.log("Set", "Monitor show memory: " + MatusConfig.bar.monitors.showMemory);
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
                    MatusConfig.bar.monitors.gpuSelection = index;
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
        active: MatusConfig.bar.monitors.showGpu
        subtitle: MatusConfig.bar.monitors.showGpu ? "Show the GPU usage ring on the bar" : "Hide the GPU usage ring"
        checked: MatusConfig.bar.monitors.showGpu
        onToggled: {
            MatusConfig.bar.monitors.showGpu = !MatusConfig.bar.monitors.showGpu;
            MatusLogger.log("Set", "Monitor show GPU: " + MatusConfig.bar.monitors.showGpu);
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "device_thermostat"
        title: "GPU Temperature ring"
        active: MatusConfig.bar.monitors.showGpuTemp
        subtitle: MatusConfig.bar.monitors.showGpuTemp ? "Show the GPU temperature ring on the bar" : "Hide the GPU temperature ring"
        checked: MatusConfig.bar.monitors.showGpuTemp
        onToggled: {
            MatusConfig.bar.monitors.showGpuTemp = !MatusConfig.bar.monitors.showGpuTemp;
            MatusLogger.log("Set", "Monitor show GPU temperature: " + MatusConfig.bar.monitors.showGpuTemp);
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
        value: MatusConfig.bar.monitors.cpuWarningThreshold
        from: 50
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.bar.monitors.cpuWarningThreshold = newValue;
            MatusLogger.log("Set", "CPU warning threshold: " + newValue + "%");
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Memory warning threshold"
        subtitle: "Memory ring turns red above this usage"
        iconName: "warning"
        value: MatusConfig.bar.monitors.memoryWarningThreshold
        from: 50
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.bar.monitors.memoryWarningThreshold = newValue;
            MatusLogger.log("Set", "Memory warning threshold: " + newValue + "%");
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Temperature warning threshold"
        subtitle: "Temperature ring turns red above this CPU temp"
        iconName: "warning"
        value: MatusConfig.bar.monitors.tempWarningThreshold
        from: 50
        to: 110
        stepSize: 5
        suffix: "°"
        onValueModified: function (newValue) {
            MatusConfig.bar.monitors.tempWarningThreshold = newValue;
            MatusLogger.log("Set", "Temperature warning threshold: " + newValue + "°");
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "GPU warning threshold"
        subtitle: "GPU ring turns red above this usage"
        iconName: "warning"
        value: MatusConfig.bar.monitors.gpuWarningThreshold
        from: 50
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.bar.monitors.gpuWarningThreshold = newValue;
            MatusLogger.log("Set", "GPU warning threshold: " + newValue + "%");
        }
    }

    MatusStepperRow {
        first: false
        last: true
        title: "GPU temperature warning threshold"
        subtitle: "GPU temperature ring turns red above this temp"
        iconName: "warning"
        value: MatusConfig.bar.monitors.gpuTempWarningThreshold
        from: 50
        to: 110
        stepSize: 5
        suffix: "°"
        onValueModified: function (newValue) {
            MatusConfig.bar.monitors.gpuTempWarningThreshold = newValue;
            MatusLogger.log("Set", "GPU temperature warning threshold: " + newValue + "°");
        }
    }
}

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
        subtitle: MatusConfig.bar.widgets.monitors.ringStyle === "filled" ? "Solid disc with a pie-slice fill" : "Gapped progress arcs with round caps"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Filled", "Outline"]
                currentIndex: MatusConfig.bar.widgets.monitors.ringStyle === "outline" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 0 ? "filled" : "outline";
                    MatusConfig.bar.widgets.monitors.ringStyle = style;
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
        active: MatusConfig.bar.widgets.monitors.pill
        subtitle: MatusConfig.bar.widgets.monitors.pill ? "Wrap the monitor in a compact pill" : "Show the monitor without a background"
        checked: MatusConfig.bar.widgets.monitors.pill
        onToggled: {
            MatusConfig.bar.widgets.monitors.pill = !MatusConfig.bar.widgets.monitors.pill;
            MatusLogger.log("Set", "Monitor pill background: " + MatusConfig.bar.widgets.monitors.pill);
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "percent"
        title: "Show percentage"
        active: MatusConfig.bar.widgets.monitors.showValue
        subtitle: MatusConfig.bar.widgets.monitors.showValue ? "Display usage % next to each ring" : "Show rings only"
        checked: MatusConfig.bar.widgets.monitors.showValue
        onToggled: {
            MatusConfig.bar.widgets.monitors.showValue = !MatusConfig.bar.widgets.monitors.showValue;
            MatusLogger.log("Set", "Monitor show percentage: " + MatusConfig.bar.widgets.monitors.showValue);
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
        active: MatusConfig.bar.widgets.monitors.showCpu
        subtitle: MatusConfig.bar.widgets.monitors.showCpu ? "Show the CPU usage ring on the bar" : "Hide the CPU usage ring"
        checked: MatusConfig.bar.widgets.monitors.showCpu
        onToggled: {
            MatusConfig.bar.widgets.monitors.showCpu = !MatusConfig.bar.widgets.monitors.showCpu;
            MatusLogger.log("Set", "Monitor show CPU: " + MatusConfig.bar.widgets.monitors.showCpu);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "thermostat"
        title: "CPU Temperature ring"
        active: MatusConfig.bar.widgets.monitors.showTemp
        subtitle: MatusConfig.bar.widgets.monitors.showTemp ? "Show the CPU temperature ring on the bar" : "Hide the CPU temperature ring"
        checked: MatusConfig.bar.widgets.monitors.showTemp
        onToggled: {
            MatusConfig.bar.widgets.monitors.showTemp = !MatusConfig.bar.widgets.monitors.showTemp;
            MatusLogger.log("Set", "Monitor show temperature: " + MatusConfig.bar.widgets.monitors.showTemp);
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "memory_alt"
        title: "Memory ring"
        active: MatusConfig.bar.widgets.monitors.showMemory
        subtitle: MatusConfig.bar.widgets.monitors.showMemory ? "Show the memory usage ring on the bar" : "Hide the memory usage ring"
        checked: MatusConfig.bar.widgets.monitors.showMemory
        onToggled: {
            MatusConfig.bar.widgets.monitors.showMemory = !MatusConfig.bar.widgets.monitors.showMemory;
            MatusLogger.log("Set", "Monitor show memory: " + MatusConfig.bar.widgets.monitors.showMemory);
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
                    MatusConfig.bar.widgets.monitors.gpuSelection = index;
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
        active: MatusConfig.bar.widgets.monitors.showGpu
        subtitle: MatusConfig.bar.widgets.monitors.showGpu ? "Show the GPU usage ring on the bar" : "Hide the GPU usage ring"
        checked: MatusConfig.bar.widgets.monitors.showGpu
        onToggled: {
            MatusConfig.bar.widgets.monitors.showGpu = !MatusConfig.bar.widgets.monitors.showGpu;
            MatusLogger.log("Set", "Monitor show GPU: " + MatusConfig.bar.widgets.monitors.showGpu);
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "device_thermostat"
        title: "GPU Temperature ring"
        active: MatusConfig.bar.widgets.monitors.showGpuTemp
        subtitle: MatusConfig.bar.widgets.monitors.showGpuTemp ? "Show the GPU temperature ring on the bar" : "Hide the GPU temperature ring"
        checked: MatusConfig.bar.widgets.monitors.showGpuTemp
        onToggled: {
            MatusConfig.bar.widgets.monitors.showGpuTemp = !MatusConfig.bar.widgets.monitors.showGpuTemp;
            MatusLogger.log("Set", "Monitor show GPU temperature: " + MatusConfig.bar.widgets.monitors.showGpuTemp);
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
        value: MatusConfig.bar.widgets.monitors.cpuWarningThreshold
        from: 50
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.bar.widgets.monitors.cpuWarningThreshold = newValue;
            MatusLogger.log("Set", "CPU warning threshold: " + newValue + "%");
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Memory warning threshold"
        subtitle: "Memory ring turns red above this usage"
        iconName: "warning"
        value: MatusConfig.bar.widgets.monitors.memoryWarningThreshold
        from: 50
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.bar.widgets.monitors.memoryWarningThreshold = newValue;
            MatusLogger.log("Set", "Memory warning threshold: " + newValue + "%");
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "Temperature warning threshold"
        subtitle: "Temperature ring turns red above this CPU temp"
        iconName: "warning"
        value: MatusConfig.bar.widgets.monitors.tempWarningThreshold
        from: 50
        to: 110
        stepSize: 5
        suffix: "°"
        onValueModified: function (newValue) {
            MatusConfig.bar.widgets.monitors.tempWarningThreshold = newValue;
            MatusLogger.log("Set", "Temperature warning threshold: " + newValue + "°");
        }
    }

    MatusStepperRow {
        first: false
        last: false
        title: "GPU warning threshold"
        subtitle: "GPU ring turns red above this usage"
        iconName: "warning"
        value: MatusConfig.bar.widgets.monitors.gpuWarningThreshold
        from: 50
        to: 100
        stepSize: 5
        suffix: "%"
        onValueModified: function (newValue) {
            MatusConfig.bar.widgets.monitors.gpuWarningThreshold = newValue;
            MatusLogger.log("Set", "GPU warning threshold: " + newValue + "%");
        }
    }

    MatusStepperRow {
        first: false
        last: true
        title: "GPU temperature warning threshold"
        subtitle: "GPU temperature ring turns red above this temp"
        iconName: "warning"
        value: MatusConfig.bar.widgets.monitors.gpuTempWarningThreshold
        from: 50
        to: 110
        stepSize: 5
        suffix: "°"
        onValueModified: function (newValue) {
            MatusConfig.bar.widgets.monitors.gpuTempWarningThreshold = newValue;
            MatusLogger.log("Set", "GPU temperature warning threshold: " + newValue + "°");
        }
    }
}

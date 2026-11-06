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
        title: "Style"
        active: true
        subtitle: MatusConfig.bar.widgets.monitors.style === "filled" ? "Solid disc with a pie-slice fill" : MatusConfig.bar.widgets.monitors.style === "simple" ? "Just icon and percentage" : "Gapped progress arcs with round caps"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Filled", "Outline", "Simple"]
                currentIndex: MatusConfig.bar.widgets.monitors.style === "outline" ? 1 : MatusConfig.bar.widgets.monitors.style === "simple" ? 2 : 0
                onSelected: function (index) {
                    const style = ["filled", "outline", "simple"][index]
                    MatusConfig.bar.widgets.monitors.style = style
                    MatusLogger.log("Set", "Monitor style: " + style)
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "percent"
        title: "Show percentage"
        active: MatusConfig.bar.widgets.monitors.showValue
        subtitle: MatusConfig.bar.widgets.monitors.showValue ? "Display usage % next to each ring" : "Show rings only"
        checked: MatusConfig.bar.widgets.monitors.showValue
        onToggled: {
            MatusConfig.bar.widgets.monitors.showValue = !MatusConfig.bar.widgets.monitors.showValue
            MatusLogger.log("Set", "Monitor show percentage: " + MatusConfig.bar.widgets.monitors.showValue)
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "animation"
        title: "Animate percentage"
        active: MatusConfig.bar.widgets.monitors.showValue
        subtitle: MatusConfig.bar.widgets.monitors.animateValue ? "Percentage slides in on each update" : "Percentage updates instantly"
        checked: MatusConfig.bar.widgets.monitors.animateValue
        onToggled: {
            MatusConfig.bar.widgets.monitors.animateValue = !MatusConfig.bar.widgets.monitors.animateValue
            MatusLogger.log("Set", "Monitor animate percentage: " + MatusConfig.bar.widgets.monitors.animateValue)
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "text_fields"
        title: "Percentage only"
        active: MatusConfig.bar.widgets.monitors.showValue
        subtitle: MatusConfig.bar.widgets.monitors.percentageOnly ? "Only percentage, no icon or ring" : "Keep icon or ring with percentage"
        checked: MatusConfig.bar.widgets.monitors.percentageOnly
        onToggled: {
            MatusConfig.bar.widgets.monitors.percentageOnly = !MatusConfig.bar.widgets.monitors.percentageOnly
            MatusLogger.log("Set", "Monitor percentage only: " + MatusConfig.bar.widgets.monitors.percentageOnly)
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
            MatusConfig.bar.widgets.monitors.showCpu = !MatusConfig.bar.widgets.monitors.showCpu
            MatusLogger.log("Set", "Monitor show CPU: " + MatusConfig.bar.widgets.monitors.showCpu)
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
            MatusConfig.bar.widgets.monitors.showTemp = !MatusConfig.bar.widgets.monitors.showTemp
            MatusLogger.log("Set", "Monitor show temperature: " + MatusConfig.bar.widgets.monitors.showTemp)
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
            MatusConfig.bar.widgets.monitors.showMemory = !MatusConfig.bar.widgets.monitors.showMemory
            MatusLogger.log("Set", "Monitor show memory: " + MatusConfig.bar.widgets.monitors.showMemory)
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
        subtitle: MatusGpuService.gpuName

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                customWidth: Math.round(200 * Theming.paddingMultiplier)
                // The binding re-evaluates when the probe result lands because
                // it reads both gpuCount and gpuList[i].name (a var reassignment
                // notifies dependents); plain strings match every other
                // SplitButton model.
                model: {
                    var items = []
                    var count = MatusGpuService.gpuCount
                    for (var i = 0; i < count; i++)
                        items.push(MatusGpuService.gpuList[i].name)
                    return items
                }
                currentIndex: MatusGpuService.selectedIndex
                onSelected: function (index) {
                    MatusConfig.bar.widgets.monitors.gpuSelection = index
                    var gpu = MatusGpuService.gpuList[index]
                    MatusLogger.log("Set", "Monitored GPU: " + (gpu ? gpu.name : ""))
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
            MatusConfig.bar.widgets.monitors.showGpu = !MatusConfig.bar.widgets.monitors.showGpu
            MatusLogger.log("Set", "Monitor show GPU: " + MatusConfig.bar.widgets.monitors.showGpu)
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
            MatusConfig.bar.widgets.monitors.showGpuTemp = !MatusConfig.bar.widgets.monitors.showGpuTemp
            MatusLogger.log("Set", "Monitor show GPU temperature: " + MatusConfig.bar.widgets.monitors.showGpuTemp)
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
            MatusConfig.bar.widgets.monitors.cpuWarningThreshold = newValue
            MatusLogger.log("Set", "CPU warning threshold: " + newValue + "%")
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
            MatusConfig.bar.widgets.monitors.memoryWarningThreshold = newValue
            MatusLogger.log("Set", "Memory warning threshold: " + newValue + "%")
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
            MatusConfig.bar.widgets.monitors.tempWarningThreshold = newValue
            MatusLogger.log("Set", "Temperature warning threshold: " + newValue + "°")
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
            MatusConfig.bar.widgets.monitors.gpuWarningThreshold = newValue
            MatusLogger.log("Set", "GPU warning threshold: " + newValue + "%")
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
            MatusConfig.bar.widgets.monitors.gpuTempWarningThreshold = newValue
            MatusLogger.log("Set", "GPU temperature warning threshold: " + newValue + "°")
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Resources settings — enable toggle, layout orientation, fill style, and per-card toggles.
HubPageBase {
    id: root

    // --- Fill Mode Model ---
    readonly property var fillModeModel: [
        {
            "text": "Wave",
            "icon": "waves",
            "value": "wave"
        },
        {
            "text": "Linear",
            "icon": "align_vertical_bottom",
            "value": "linear"
        },
        {
            "text": "Shape",
            "icon": "shapes",
            "value": "shape"
        }
    ]

    readonly property var styleModel: [
        {
            "text": "Glass",
            "value": "glass"
        },
        {
            "text": "Material",
            "value": "material"
        },
        {
            "text": "Blur",
            "value": "blur"
        }
    ]

    // --- Helper Functions ---
    function fillModeIndex() {
        var mode = MatusConfig.backgroundWidgets.resources.fillMode || "wave"
        for (let i = 0; i < fillModeModel.length; i++) {
            if (fillModeModel[i].value === mode)
                return i
        }
        return 0
    }

    function styleIndex() {
        var s = MatusConfig.backgroundWidgets.resources.style || "material"
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "System Resources Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "System Resources"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.resources.enabled
        iconName: "memory"
        title: "System resources"
        subtitle: "Hardware usage and stat cards"
        active: MatusConfig.backgroundWidgets.resources.enabled
        checked: MatusConfig.backgroundWidgets.resources.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.resources.enabled = !MatusConfig.backgroundWidgets.resources.enabled
            MatusLogger.log("Set", "Resources enabled: " + MatusConfig.backgroundWidgets.resources.enabled)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled
        first: false
        last: false
        iconName: "dashboard_customize"
        title: "Free positioning"
        subtitle: "Drag and position each resource card freely across the desktop"
        active: MatusConfig.backgroundWidgets.resources.freePositioning
        checked: MatusConfig.backgroundWidgets.resources.freePositioning
        onToggled: {
            MatusConfig.backgroundWidgets.resources.freePositioning = !MatusConfig.backgroundWidgets.resources.freePositioning
            MatusLogger.log("Set", "Resources free positioning: " + MatusConfig.backgroundWidgets.resources.freePositioning)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled && !MatusConfig.backgroundWidgets.resources.freePositioning
        first: false
        last: false
        iconName: "view_column"
        title: "Vertical layout"
        subtitle: "Stack stat cards vertically instead of in a row"
        active: MatusConfig.backgroundWidgets.resources.vertical
        checked: MatusConfig.backgroundWidgets.resources.vertical
        onToggled: {
            MatusConfig.backgroundWidgets.resources.vertical = !MatusConfig.backgroundWidgets.resources.vertical
            MatusLogger.log("Set", "Resources vertical: " + MatusConfig.backgroundWidgets.resources.vertical)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled
        first: false
        last: false
        interactive: false
        iconName: "waves"
        title: "Fill style"
        subtitle: "Animated wave, smooth linear level, or morphing M3 shape"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.fillModeModel
                currentIndex: root.fillModeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.resources.fillMode = root.fillModeModel[index].value
                    MatusLogger.log("Set", "Resources fill mode: " + root.fillModeModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Preset"
        subtitle: "Ambient glass reflection or solid Material surface"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.styleModel
                currentIndex: root.styleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.resources.style = root.styleModel[index].value
                    MatusLogger.log("Set", "Resources preset: " + root.styleModel[index].value)
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled
        first: false
        last: false
        iconName: "memory"
        title: "Processor (CPU)"
        subtitle: "CPU load percentage and core temperature"
        active: MatusConfig.backgroundWidgets.resources.showCpu
        checked: MatusConfig.backgroundWidgets.resources.showCpu
        onToggled: {
            MatusConfig.backgroundWidgets.resources.showCpu = !MatusConfig.backgroundWidgets.resources.showCpu
            MatusLogger.log("Set", "Resources show CPU: " + MatusConfig.backgroundWidgets.resources.showCpu)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled
        first: false
        last: false
        iconName: "memory_alt"
        title: "Memory (RAM)"
        subtitle: "Memory usage and used/total gigabytes"
        active: MatusConfig.backgroundWidgets.resources.showRam
        checked: MatusConfig.backgroundWidgets.resources.showRam
        onToggled: {
            MatusConfig.backgroundWidgets.resources.showRam = !MatusConfig.backgroundWidgets.resources.showRam
            MatusLogger.log("Set", "Resources show RAM: " + MatusConfig.backgroundWidgets.resources.showRam)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled
        first: false
        last: false
        iconName: "developer_board"
        title: "Graphics (GPU)"
        subtitle: "GPU utilization and temperature"
        active: MatusConfig.backgroundWidgets.resources.showGpu
        checked: MatusConfig.backgroundWidgets.resources.showGpu
        onToggled: {
            MatusConfig.backgroundWidgets.resources.showGpu = !MatusConfig.backgroundWidgets.resources.showGpu
            MatusLogger.log("Set", "Resources show GPU: " + MatusConfig.backgroundWidgets.resources.showGpu)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled
        first: false
        last: false
        iconName: "storage"
        title: "Storage (Disk)"
        subtitle: "Primary disk utilization and capacity"
        active: MatusConfig.backgroundWidgets.resources.showDisk
        checked: MatusConfig.backgroundWidgets.resources.showDisk
        onToggled: {
            MatusConfig.backgroundWidgets.resources.showDisk = !MatusConfig.backgroundWidgets.resources.showDisk
            MatusLogger.log("Set", "Resources show Disk: " + MatusConfig.backgroundWidgets.resources.showDisk)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled
        first: false
        last: false
        iconName: "battery_charging_full"
        title: "Battery"
        subtitle: "Laptop battery percentage and charging state"
        active: MatusConfig.backgroundWidgets.resources.showBattery
        checked: MatusConfig.backgroundWidgets.resources.showBattery
        onToggled: {
            MatusConfig.backgroundWidgets.resources.showBattery = !MatusConfig.backgroundWidgets.resources.showBattery
            MatusLogger.log("Set", "Resources show Battery: " + MatusConfig.backgroundWidgets.resources.showBattery)
        }
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.resources.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.resources.scale = newValue / 100
            MatusLogger.log("Set", "Resources scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.resources.scale = 1.0
            MatusLogger.log("Set", "Resources scale reset to 100%")
        }
    }
}

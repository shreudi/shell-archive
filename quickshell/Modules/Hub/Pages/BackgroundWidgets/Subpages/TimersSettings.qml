pragma ComponentBehavior: Bound

import "../Components"
import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Timers settings — enable toggle, style preset, and vertical layout switch.
HubPageBase {
    id: root

    // --- Models ---

    readonly property var presetModel: [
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

    // --- Index helpers ---

    function presetIndex() {
        var s = MatusConfig.backgroundWidgets.timers.style || "material"
        for (let i = 0; i < presetModel.length; i++) {
            if (presetModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "Productivity Timers Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "Productivity Timers"
    }

    MatusToggleRow {
        configKey: "backgroundWidgets.timers.enabled"
        iconName: "timer"
        title: "Productivity timers"
        subtitle: "Pomodoro, stopwatch and countdown cards"
        active: MatusConfig.backgroundWidgets.timers.enabled
        checked: MatusConfig.backgroundWidgets.timers.enabled
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.timers.enabled
        interactive: false
        iconName: "category"
        title: "Preset"
        subtitle: "Ambient glass reflection, frosted blur or solid Material surface"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.presetModel
                currentIndex: root.presetIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.timers.style = root.presetModel[index].value
                    MatusLogger.log("Set", "Timers preset: " + root.presetModel[index].value)
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.timers.enabled
        configKey: "backgroundWidgets.timers.vertical"
        iconName: "view_column"
        title: "Vertical layout"
        subtitle: "Stack the three timer cards instead of a row"
        active: MatusConfig.backgroundWidgets.timers.vertical
        checked: MatusConfig.backgroundWidgets.timers.vertical
    }

    WidgetScaleSliderRow {
        visible: MatusConfig.backgroundWidgets.timers.enabled
        scaleValue: MatusConfig.backgroundWidgets.timers.scale ?? 1.0
        onScaleCommitted: function (newScale) {
            MatusConfig.backgroundWidgets.timers.scale = newScale
            MatusLogger.log("Set", "Timers scale: " + Math.round(newScale * 100) + "%")
        }
    }
}

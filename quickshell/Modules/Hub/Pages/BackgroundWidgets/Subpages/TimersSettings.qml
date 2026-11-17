pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components
import "../Components"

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
        first: true
        last: !MatusConfig.backgroundWidgets.timers.enabled
        iconName: "timer"
        title: "Productivity timers"
        subtitle: "Pomodoro, stopwatch and countdown cards"
        active: MatusConfig.backgroundWidgets.timers.enabled
        checked: MatusConfig.backgroundWidgets.timers.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.timers.enabled = !MatusConfig.backgroundWidgets.timers.enabled
            MatusLogger.log("Set", "Timers enabled: " + MatusConfig.backgroundWidgets.timers.enabled)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.timers.enabled
        first: false
        last: false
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
        first: false
        last: false
        iconName: "view_column"
        title: "Vertical layout"
        subtitle: "Stack the three timer cards instead of a row"
        active: MatusConfig.backgroundWidgets.timers.vertical
        checked: MatusConfig.backgroundWidgets.timers.vertical
        onToggled: {
            MatusConfig.backgroundWidgets.timers.vertical = !MatusConfig.backgroundWidgets.timers.vertical
            MatusLogger.log("Set", "Timers vertical: " + MatusConfig.backgroundWidgets.timers.vertical)
        }
    }

    WidgetScaleSliderRow {
        visible: MatusConfig.backgroundWidgets.timers.enabled
        first: false
        last: true
        scaleValue: MatusConfig.backgroundWidgets.timers.scale ?? 1.0
        onScaleCommitted: function (newScale) {
            MatusConfig.backgroundWidgets.timers.scale = newScale
            MatusLogger.log("Set", "Timers scale: " + Math.round(newScale * 100) + "%")
        }
    }
}

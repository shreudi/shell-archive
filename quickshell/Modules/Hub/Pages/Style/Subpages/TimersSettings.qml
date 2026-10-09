pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Timers settings — enable toggle, style preset, and vertical layout switch.
// Inline section of BackgroundWidgetsSettings (not a sub-page).
Column {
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
        var s = MatusConfig.backgroundWidgets.timers.style || "glass";
        for (let i = 0; i < presetModel.length; i++) {
            if (presetModel[i].value === s)
                return i;
        }
        return 0;
    }

    // --- Bindings ---

    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    // --- Rows ---

    HubSectionHeader {
        first: false
        text: "Timers"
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
            MatusConfig.backgroundWidgets.timers.enabled = !MatusConfig.backgroundWidgets.timers.enabled;
            MatusLogger.log("Set", "Timers enabled: " + MatusConfig.backgroundWidgets.timers.enabled);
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
                    MatusConfig.backgroundWidgets.timers.style = root.presetModel[index].value;
                    MatusLogger.log("Set", "Timers preset: " + root.presetModel[index].value);
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.timers.enabled
        first: false
        last: true
        iconName: "view_column"
        title: "Vertical layout"
        subtitle: "Stack the three timer cards instead of a row"
        active: MatusConfig.backgroundWidgets.timers.vertical
        checked: MatusConfig.backgroundWidgets.timers.vertical
        onToggled: {
            MatusConfig.backgroundWidgets.timers.vertical = !MatusConfig.backgroundWidgets.timers.vertical;
            MatusLogger.log("Set", "Timers vertical: " + MatusConfig.backgroundWidgets.timers.vertical);
        }
    }
}

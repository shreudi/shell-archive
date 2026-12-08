pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.BackgroundWidgets.Components as BWComponents

HubPageBase {
    id: root

    readonly property var globalStyleModel: [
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
        },
        {
            "text": "Custom",
            "value": "custom"
        }
    ]

    // Holds the master button on the target preset while the batch of config writes lands,
    // so the highlight does not flap through "Custom" after each intermediate write.
    property bool applyingGlobalStyle: false
    property int pendingGlobalStyleIndex: 0

    function globalStyleIndex() {
        if (root.applyingGlobalStyle)
            return root.pendingGlobalStyleIndex
        var bw = MatusConfig.backgroundWidgets
        var styles = [bw.clock.cookie.style, bw.clock.pixel.style, bw.clock.stacked.style, bw.weather.card.style, bw.weather.pill.style, bw.calendar.style, bw.todo.style, bw.notes.style, bw.timers.style, bw.resources.style, bw.usercard.style, bw.media.style]
        for (var i = 1; i < styles.length; i++) {
            if (styles[i] !== styles[0])
                return globalStyleModel.length - 1
        }
        for (var j = 0; j < globalStyleModel.length; j++) {
            if (globalStyleModel[j].value === styles[0])
                return j
        }
        return globalStyleModel.length - 1
    }

    function applyGlobalStyle(index) {
        if (index === globalStyleModel.length - 1)
            return
        // Custom is a derived state, not settable
        root.applyingGlobalStyle = true
        root.pendingGlobalStyleIndex = index
        var style = globalStyleModel[index].value
        MatusConfig.backgroundWidgets.clock.cookie.style = style
        MatusConfig.backgroundWidgets.clock.pixel.style = style
        MatusConfig.backgroundWidgets.clock.stacked.style = style
        MatusConfig.backgroundWidgets.weather.card.style = style
        MatusConfig.backgroundWidgets.weather.pill.style = style
        MatusConfig.backgroundWidgets.calendar.style = style
        MatusConfig.backgroundWidgets.todo.style = style
        MatusConfig.backgroundWidgets.notes.style = style
        MatusConfig.backgroundWidgets.timers.style = style
        MatusConfig.backgroundWidgets.resources.style = style
        MatusConfig.backgroundWidgets.usercard.style = style
        MatusConfig.backgroundWidgets.media.style = style
        root.applyingGlobalStyle = false
        MatusLogger.log("Set", "Global widget style: " + style)
    }

    title: "Background Widgets"

    MatusToggleRow {
        configKey: "backgroundWidgets.enabled"
        iconName: "widgets"
        title: "Enable background widgets"
        subtitle: MatusConfig.backgroundWidgets.enabled ? "Load background widgets on the desktop" : "All background widgets disabled"
        active: MatusConfig.backgroundWidgets.enabled
        checked: MatusConfig.backgroundWidgets.enabled
    }

    MatusConnectedRow {
        interactive: false
        active: true
        iconName: "style"
        title: "Widget style"
        subtitle: "One preset for every widget. Per-widget overrides show as Custom."

        rightChildren: [
            MatusSplitButton {
                model: root.globalStyleModel
                currentIndex: root.globalStyleIndex()
                onSelected: function (index) {
                    root.applyGlobalStyle(index)
                }
            }
        ]
    }

    // Widget Categories section
    HubSectionHeader {
        text: "Widget Categories"
    }

    BWComponents.BackgroundWidgetsCatalog {
        Layout.fillWidth: true
        columns: 3
        onOpenWidgetSettings: (_, subPageIdx) => root.hubState.openSubPage(subPageIdx)
    }
}

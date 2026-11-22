pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Rows
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.BackgroundWidgets.Components as BWComponents

HubPageBase {
    id: root

    // --- Global Style ---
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
        var styles = [bw.clock.cookie.style, bw.clock.pixel.style, bw.clock.stacked.style, bw.weather.card.style, bw.weather.pill.style, bw.calendar.style, bw.todo.style, bw.notes.style, bw.timers.style, bw.resources.style, bw.usercard.style, bw.media.style, bw.imageConverter.style]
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
        MatusConfig.backgroundWidgets.imageConverter.style = style
        root.applyingGlobalStyle = false
        MatusLogger.log("Set", "Global widget style: " + style)
    }

    // Fully clears the desktop canvas (disables them)
    function removeAllWidgets() {
        MatusConfig.visualiser.enabled = false
        MatusConfig.backgroundWidgets.clock.cookie.enabled = false
        MatusConfig.backgroundWidgets.clock.pixel.enabled = false
        MatusConfig.backgroundWidgets.clock.stacked.enabled = false
        MatusConfig.backgroundWidgets.clock.smooth.enabled = false
        MatusConfig.backgroundWidgets.atAGlance.enabled = false
        MatusConfig.backgroundWidgets.weather.card.enabled = false
        MatusConfig.backgroundWidgets.weather.pill.enabled = false
        MatusConfig.backgroundWidgets.calendar.enabled = false
        MatusConfig.backgroundWidgets.todo.enabled = false
        MatusConfig.backgroundWidgets.notes.enabled = false
        MatusConfig.backgroundWidgets.timers.enabled = false
        MatusConfig.backgroundWidgets.resources.enabled = false
        MatusConfig.backgroundWidgets.usercard.enabled = false
        MatusConfig.backgroundWidgets.media.enabled = false
        MatusConfig.backgroundWidgets.lyrics.enabled = false
        MatusConfig.backgroundWidgets.customImage.enabled = false
        MatusConfig.backgroundWidgets.sticker.enabled = false
        MatusConfig.backgroundWidgets.customText.enabled = false
        MatusConfig.backgroundWidgets.imageConverter.enabled = false
        MatusLogger.log("Set", "Removed all background widgets")
    }

    // --- Bindings ---
    title: "Background Widgets"
    titleIconName: "widgets"

    MatusToggleRow {
        first: true
        last: false
        iconName: "widgets"
        title: "Enable background widgets"
        subtitle: MatusConfig.backgroundWidgets.enabled ? "Load background widgets on the desktop" : "All background widgets disabled"
        active: MatusConfig.backgroundWidgets.enabled
        checked: MatusConfig.backgroundWidgets.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.enabled = !MatusConfig.backgroundWidgets.enabled
            MatusLogger.log("Set", "Background widgets enabled: " + MatusConfig.backgroundWidgets.enabled)
        }
    }

    MatusConnectedRow {
        first: false
        last: false
        interactive: false
        active: true
        iconName: "style"
        title: "Widget style"
        subtitle: "One preset for every widget. Per-widget overrides show as Custom."

        rightChildren: [
            MatusConnectedButton {
                model: root.globalStyleModel
                currentIndex: root.globalStyleIndex()
                onSelected: function (index) {
                    root.applyGlobalStyle(index)
                }
            }
        ]
    }

    MatusSliderRow {
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Global widget scale"
        subtitle: "Master scale multiplier for all desktop background widgets"
        value: Math.round((MatusConfig.backgroundWidgets.globalScale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.globalScale = newValue / 100
            MatusLogger.log("Set", "Global widget scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.globalScale = 1.0
            MatusLogger.log("Set", "Global widget scale reset to 100%")
        }
    }

    // --- Widget Categories Section ---
    HubSectionHeader {
        first: false
        text: "Widget Categories"
    }

    // Clocks
    MatusDetailConnectedRow {
        first: true
        last: false
        iconName: "schedule"
        title: "Clocks"

        Item {
            width: parent ? parent.width : 0
            implicitHeight: clockGrid.implicitHeight + Theming.spacingLg * 2

            GridLayout {
                id: clockGrid

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.spacingLg
                columns: 3
                columnSpacing: Theming.spacingMd
                rowSpacing: Theming.spacingLg

                BWComponents.BackgroundWidgetTile {
                    name: "Cookie Clock"
                    isAdded: MatusConfig.backgroundWidgets.clock.cookie.enabled
                    subPageIdx: 1
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.clock.cookie.enabled = !MatusConfig.backgroundWidgets.clock.cookie.enabled
                        MatusLogger.log("Set", "Cookie clock enabled: " + MatusConfig.backgroundWidgets.clock.cookie.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Pixel Clock"
                    isAdded: MatusConfig.backgroundWidgets.clock.pixel.enabled
                    subPageIdx: 2
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.clock.pixel.enabled = !MatusConfig.backgroundWidgets.clock.pixel.enabled
                        MatusLogger.log("Set", "Pixel clock enabled: " + MatusConfig.backgroundWidgets.clock.pixel.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Stacked Clock"
                    isAdded: MatusConfig.backgroundWidgets.clock.stacked.enabled
                    subPageIdx: 3
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.clock.stacked.enabled = !MatusConfig.backgroundWidgets.clock.stacked.enabled
                        MatusLogger.log("Set", "Stacked clock enabled: " + MatusConfig.backgroundWidgets.clock.stacked.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Smooth Clock"
                    isAdded: MatusConfig.backgroundWidgets.clock.smooth.enabled
                    subPageIdx: 4
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.clock.smooth.enabled = !MatusConfig.backgroundWidgets.clock.smooth.enabled
                        MatusLogger.log("Set", "Smooth clock enabled: " + MatusConfig.backgroundWidgets.clock.smooth.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }
            }
        }
    }

    // Weather
    MatusDetailConnectedRow {
        first: false
        last: false
        iconName: "partly_cloudy_day"
        title: "Weather"

        Item {
            width: parent ? parent.width : 0
            implicitHeight: weatherGrid.implicitHeight + Theming.spacingLg * 2

            GridLayout {
                id: weatherGrid

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.spacingLg
                columns: 3
                columnSpacing: Theming.spacingMd
                rowSpacing: Theming.spacingLg

                BWComponents.BackgroundWidgetTile {
                    name: "Weather Pill"
                    isAdded: MatusConfig.backgroundWidgets.weather.pill.enabled
                    subPageIdx: 5
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.weather.pill.enabled = !MatusConfig.backgroundWidgets.weather.pill.enabled
                        MatusLogger.log("Set", "Weather pill enabled: " + MatusConfig.backgroundWidgets.weather.pill.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Weather Card"
                    isAdded: MatusConfig.backgroundWidgets.weather.card.enabled
                    subPageIdx: 6
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.weather.card.enabled = !MatusConfig.backgroundWidgets.weather.card.enabled
                        MatusLogger.log("Set", "Weather card enabled: " + MatusConfig.backgroundWidgets.weather.card.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                Item {
                    Layout.fillWidth: true
                }
            }
        }
    }

    // Productivity
    MatusDetailConnectedRow {
        first: false
        last: false
        iconName: "checklist"
        title: "Productivity"

        Item {
            width: parent ? parent.width : 0
            implicitHeight: prodGrid.implicitHeight + Theming.spacingLg * 2

            GridLayout {
                id: prodGrid

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.spacingLg
                columns: 3
                columnSpacing: Theming.spacingMd
                rowSpacing: Theming.spacingLg

                BWComponents.BackgroundWidgetTile {
                    name: "Calendar"
                    isAdded: MatusConfig.backgroundWidgets.calendar.enabled
                    subPageIdx: 8
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.calendar.enabled = !MatusConfig.backgroundWidgets.calendar.enabled
                        MatusLogger.log("Set", "Calendar enabled: " + MatusConfig.backgroundWidgets.calendar.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Todo Checklist"
                    isAdded: MatusConfig.backgroundWidgets.todo.enabled
                    subPageIdx: 9
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.todo.enabled = !MatusConfig.backgroundWidgets.todo.enabled
                        MatusLogger.log("Set", "Todo enabled: " + MatusConfig.backgroundWidgets.todo.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Sticky Notes"
                    isAdded: MatusConfig.backgroundWidgets.notes.enabled
                    subPageIdx: 10
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.notes.enabled = !MatusConfig.backgroundWidgets.notes.enabled
                        MatusLogger.log("Set", "Notes enabled: " + MatusConfig.backgroundWidgets.notes.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Timers"
                    isAdded: MatusConfig.backgroundWidgets.timers.enabled
                    subPageIdx: 11
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.timers.enabled = !MatusConfig.backgroundWidgets.timers.enabled
                        MatusLogger.log("Set", "Timers enabled: " + MatusConfig.backgroundWidgets.timers.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                Item {
                    Layout.fillWidth: true
                }

                Item {
                    Layout.fillWidth: true
                }
            }
        }
    }

    // System & Media
    MatusDetailConnectedRow {
        first: false
        last: false
        iconName: "memory"
        title: "System & Media"

        Item {
            width: parent ? parent.width : 0
            implicitHeight: sysGrid.implicitHeight + Theming.spacingLg * 2

            GridLayout {
                id: sysGrid

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.spacingLg
                columns: 3
                columnSpacing: Theming.spacingMd
                rowSpacing: Theming.spacingLg

                BWComponents.BackgroundWidgetTile {
                    name: "System Resources"
                    isAdded: MatusConfig.backgroundWidgets.resources.enabled
                    subPageIdx: 12
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.resources.enabled = !MatusConfig.backgroundWidgets.resources.enabled
                        MatusLogger.log("Set", "Resources enabled: " + MatusConfig.backgroundWidgets.resources.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Media Player"
                    isAdded: MatusConfig.backgroundWidgets.media.enabled
                    subPageIdx: 13
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.media.enabled = !MatusConfig.backgroundWidgets.media.enabled
                        MatusLogger.log("Set", "Media enabled: " + MatusConfig.backgroundWidgets.media.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Lyrics"
                    isAdded: MatusConfig.backgroundWidgets.lyrics.enabled
                    subPageIdx: 20
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.lyrics.enabled = !MatusConfig.backgroundWidgets.lyrics.enabled
                        MatusLogger.log("Set", "Lyrics enabled: " + MatusConfig.backgroundWidgets.lyrics.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Audio Visualiser"
                    isAdded: MatusConfig.visualiser.enabled
                    subPageIdx: 14
                    onToggleAdded: {
                        MatusConfig.visualiser.enabled = !MatusConfig.visualiser.enabled
                        MatusLogger.log("Set", "Visualiser enabled: " + MatusConfig.visualiser.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Image Converter"
                    isAdded: MatusConfig.backgroundWidgets.imageConverter.enabled
                    subPageIdx: 19
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.imageConverter.enabled = !MatusConfig.backgroundWidgets.imageConverter.enabled
                        MatusLogger.log("Set", "Image converter enabled: " + MatusConfig.backgroundWidgets.imageConverter.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                Item {
                    Layout.fillWidth: true
                }

                Item {
                    Layout.fillWidth: true
                }
            }
        }
    }

    // Custom & Personal
    MatusDetailConnectedRow {
        first: false
        last: false
        iconName: "palette"
        title: "Custom & Personal"

        Item {
            width: parent ? parent.width : 0
            implicitHeight: customGrid.implicitHeight + Theming.spacingLg * 2

            GridLayout {
                id: customGrid

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.spacingLg
                columns: 3
                columnSpacing: Theming.spacingMd
                rowSpacing: Theming.spacingLg

                BWComponents.BackgroundWidgetTile {
                    name: "At a Glance"
                    isAdded: MatusConfig.backgroundWidgets.atAGlance.enabled
                    subPageIdx: 7
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.atAGlance.enabled = !MatusConfig.backgroundWidgets.atAGlance.enabled
                        MatusLogger.log("Set", "At a Glance enabled: " + MatusConfig.backgroundWidgets.atAGlance.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Custom Text"
                    isAdded: MatusConfig.backgroundWidgets.customText.enabled
                    subPageIdx: 16
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.customText.enabled = !MatusConfig.backgroundWidgets.customText.enabled
                        MatusLogger.log("Set", "Custom text enabled: " + MatusConfig.backgroundWidgets.customText.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "User Card"
                    isAdded: MatusConfig.backgroundWidgets.usercard.enabled
                    subPageIdx: 17
                    onToggleAdded: {
                        MatusConfig.backgroundWidgets.usercard.enabled = !MatusConfig.backgroundWidgets.usercard.enabled
                        MatusLogger.log("Set", "User card enabled: " + MatusConfig.backgroundWidgets.usercard.enabled)
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Custom Images"
                    subtitle: (MatusConfig.backgroundWidgets.customImage.images || []).length > 0 ? ((MatusConfig.backgroundWidgets.customImage.images || []).length + " pinned") : ""
                    isAdded: MatusConfig.backgroundWidgets.customImage.enabled && (MatusConfig.backgroundWidgets.customImage.images || []).length > 0
                    subPageIdx: 15
                    onToggleAdded: {
                        if ((MatusConfig.backgroundWidgets.customImage.images || []).length === 0) {
                            var arr = []
                            arr.push({
                                id: Date.now().toString(36) + "_1",
                                path: "",
                                size: 200,
                                shape: "Rounded",
                                cornerRadius: 24,
                                x: -1,
                                y: -1
                            })
                            MatusConfig.backgroundWidgets.customImage.images = arr
                            MatusConfig.backgroundWidgets.customImage.enabled = true
                            MatusLogger.log("Set", "Custom image added to desktop")
                        } else {
                            MatusConfig.backgroundWidgets.customImage.enabled = !MatusConfig.backgroundWidgets.customImage.enabled
                            MatusLogger.log("Set", "Custom image enabled: " + MatusConfig.backgroundWidgets.customImage.enabled)
                        }
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                BWComponents.BackgroundWidgetTile {
                    name: "Stickers"
                    subtitle: (MatusConfig.backgroundWidgets.sticker.stickers || []).length > 0 ? ((MatusConfig.backgroundWidgets.sticker.stickers || []).length + " pinned") : ""
                    isAdded: MatusConfig.backgroundWidgets.sticker.enabled && (MatusConfig.backgroundWidgets.sticker.stickers || []).length > 0
                    subPageIdx: 18
                    onToggleAdded: {
                        if ((MatusConfig.backgroundWidgets.sticker.stickers || []).length === 0) {
                            var arr = []
                            arr.push({
                                id: Date.now().toString(36) + "_1",
                                path: "",
                                size: 200,
                                outlineWidth: 8,
                                x: -1,
                                y: -1
                            })
                            MatusConfig.backgroundWidgets.sticker.stickers = arr
                            MatusConfig.backgroundWidgets.sticker.enabled = true
                            MatusLogger.log("Set", "Sticker added to desktop")
                        } else {
                            MatusConfig.backgroundWidgets.sticker.enabled = !MatusConfig.backgroundWidgets.sticker.enabled
                            MatusLogger.log("Set", "Stickers enabled: " + MatusConfig.backgroundWidgets.sticker.enabled)
                        }
                    }
                    onOpenSettings: root.hubState.openSubPage(subPageIdx)
                }

                Item {
                    Layout.fillWidth: true
                }
            }
        }
    }

    // --- Remove All Widgets ---
    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        active: true
        iconName: "layers_clear"
        title: "Remove all widgets"
        subtitle: "Fully clears the desktop canvas for a clean slate. Re-add widgets individually at any time."

        rightChildren: [
            MatusConnectedButton {
                model: [
                    {
                        "text": "Remove all"
                    }
                ]
                currentIndex: -1
                onSelected: function () {
                    removeAllPopup.show()
                }
            }
        ]
    }

    // Destructive-canvas-clear confirmation
    MatusConfirmPopup {
        id: removeAllPopup

        bar: ({
                "screen": Quickshell.screens[0]
            })
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        title: "Remove all widgets"
        subtitle: "This clears the entire desktop canvas"
        description: "Every widget and the audio visualiser will be fully removed from the desktop. Re-add the ones you want from the categories above."
        confirmLabel: "Remove all"
        onConfirmed: root.removeAllWidgets()
    }
}

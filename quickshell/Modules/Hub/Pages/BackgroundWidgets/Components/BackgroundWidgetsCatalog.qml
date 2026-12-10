pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Rows

// Shared background-widget category grids + "Remove all widgets" row, reused by
// Hub's BackgroundWidgetsHome and the EditModeDrawer catalog.
ColumnLayout {
    id: root

    property int columns: 3
    property var tone: null

    readonly property bool confirmOpen: removeAllPopup.isOpen

    signal openWidgetSettings(string registryId, int subPageIdx)

    function _toggleArrayWidget(id, container, listKey, defaultFactory, logLabel) {
        var existing = container[listKey] || []
        if (existing.length === 0) {
            var next = [defaultFactory()]
            if (MatusEditMode.active) {
                var prevEnabled = container.enabled === true
                MatusEditMode.historyPush({
                    undo: () => {
                        container[listKey] = []
                        container.enabled = prevEnabled
                    },
                    redo: () => {
                        container[listKey] = next
                        container.enabled = true
                    }
                })
            }
            container[listKey] = next
            container.enabled = true
            MatusLogger.log("Set", logLabel + " added to desktop")
            return
        }
        if (MatusEditMode.active) {
            MatusEditMode.toggleWidget(id)
        } else {
            container.enabled = !container.enabled
            MatusLogger.log("Set", logLabel + " enabled: " + container.enabled)
        }
    }

    function _toggleWidget(id) {
        if (id === "customImage") {
            root._toggleArrayWidget(id, MatusConfig.backgroundWidgets.customImage, "images", function () {
                return {
                    id: Date.now().toString(36) + "_1",
                    path: "",
                    size: 200,
                    shape: "Rounded",
                    cornerRadius: 24,
                    x: -1,
                    y: -1
                }
            }, "Custom image")
            return
        }
        if (id === "sticker") {
            root._toggleArrayWidget(id, MatusConfig.backgroundWidgets.sticker, "stickers", function () {
                return {
                    id: Date.now().toString(36) + "_1",
                    path: "",
                    size: 200,
                    outlineWidth: 8,
                    x: -1,
                    y: -1
                }
            }, "Sticker")
            return
        }
        if (MatusEditMode.active) {
            MatusEditMode.toggleWidget(id)
        } else {
            var node = MatusWidgetRegistry.configNode(id)
            if (node) {
                node.enabled = !node.enabled
                MatusLogger.log("Set", id + " enabled: " + node.enabled)
            }
        }
    }

    function _removeAllWidgets() {
        if (MatusEditMode.active) {
            MatusEditMode.removeAllWidgets()
            return
        }
        var entries = MatusWidgetRegistry.entries
        for (var i = 0; i < entries.length; i++) {
            var node = MatusWidgetRegistry.configNode(entries[i].id)
            if (node)
                node.enabled = false
        }
        MatusLogger.log("Set", "Removed all background widgets")
    }

    function _spacerCount(itemCount) {
        return (root.columns - (itemCount % root.columns)) % root.columns
    }

    spacing: Math.round(2 * Theming.spacingMultiplier)

    // Clocks
    MatusDetailConnectedRow {
        first: true
        tone: root.tone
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
                columns: root.columns
                columnSpacing: Theming.spacingMd
                rowSpacing: Theming.spacingLg

                BackgroundWidgetTile {
                    name: "Cookie Clock"
                    iconName: "schedule"
                    isAdded: MatusConfig.backgroundWidgets.clock.cookie.enabled
                    subPageIdx: 1
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("clock.cookie")
                    onOpenSettings: root.openWidgetSettings("clock.cookie", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Pixel Clock"
                    iconName: "dialpad"
                    isAdded: MatusConfig.backgroundWidgets.clock.pixel.enabled
                    subPageIdx: 2
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("clock.pixel")
                    onOpenSettings: root.openWidgetSettings("clock.pixel", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Stacked Clock"
                    iconName: "view_agenda"
                    isAdded: MatusConfig.backgroundWidgets.clock.stacked.enabled
                    subPageIdx: 3
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("clock.stacked")
                    onOpenSettings: root.openWidgetSettings("clock.stacked", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Smooth Clock"
                    iconName: "access_time"
                    isAdded: MatusConfig.backgroundWidgets.clock.smooth.enabled
                    subPageIdx: 4
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("clock.smooth")
                    onOpenSettings: root.openWidgetSettings("clock.smooth", subPageIdx)
                }

                Repeater {
                    model: root._spacerCount(4)

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                    }
                }
            }
        }
    }

    // Weather
    MatusDetailConnectedRow {
        tone: root.tone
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
                columns: root.columns
                columnSpacing: Theming.spacingMd
                rowSpacing: Theming.spacingLg

                BackgroundWidgetTile {
                    name: "Weather Pill"
                    iconName: "cloud"
                    isAdded: MatusConfig.backgroundWidgets.weather.pill.enabled
                    subPageIdx: 5
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("weather.pill")
                    onOpenSettings: root.openWidgetSettings("weather.pill", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Weather Card"
                    iconName: "partly_cloudy_day"
                    isAdded: MatusConfig.backgroundWidgets.weather.card.enabled
                    subPageIdx: 6
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("weather.card")
                    onOpenSettings: root.openWidgetSettings("weather.card", subPageIdx)
                }

                Repeater {
                    model: root._spacerCount(2)

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                    }
                }
            }
        }
    }

    // Productivity
    MatusDetailConnectedRow {
        tone: root.tone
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
                columns: root.columns
                columnSpacing: Theming.spacingMd
                rowSpacing: Theming.spacingLg

                BackgroundWidgetTile {
                    name: "Calendar"
                    iconName: "calendar_today"
                    isAdded: MatusConfig.backgroundWidgets.calendar.enabled
                    subPageIdx: 8
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("calendar")
                    onOpenSettings: root.openWidgetSettings("calendar", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Todo Checklist"
                    iconName: "checklist"
                    isAdded: MatusConfig.backgroundWidgets.todo.enabled
                    subPageIdx: 9
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("todo")
                    onOpenSettings: root.openWidgetSettings("todo", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Sticky Notes"
                    iconName: "description"
                    isAdded: MatusConfig.backgroundWidgets.notes.enabled
                    subPageIdx: 10
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("notes")
                    onOpenSettings: root.openWidgetSettings("notes", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Timers"
                    iconName: "hourglass_bottom"
                    isAdded: MatusConfig.backgroundWidgets.timers.enabled
                    subPageIdx: 11
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("timers")
                    onOpenSettings: root.openWidgetSettings("timers", subPageIdx)
                }

                Repeater {
                    model: root._spacerCount(4)

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                    }
                }
            }
        }
    }

    // System & Media
    MatusDetailConnectedRow {
        tone: root.tone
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
                columns: root.columns
                columnSpacing: Theming.spacingMd
                rowSpacing: Theming.spacingLg

                BackgroundWidgetTile {
                    name: "System Resources"
                    iconName: "memory"
                    isAdded: MatusConfig.backgroundWidgets.resources.enabled
                    subPageIdx: 12
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("resources")
                    onOpenSettings: root.openWidgetSettings("resources", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Media Player"
                    iconName: "music_note"
                    isAdded: MatusConfig.backgroundWidgets.media.enabled
                    subPageIdx: 13
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("media")
                    onOpenSettings: root.openWidgetSettings("media", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Lyrics"
                    iconName: "lyrics"
                    isAdded: MatusConfig.backgroundWidgets.lyrics.enabled
                    subPageIdx: 19
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("lyrics")
                    onOpenSettings: root.openWidgetSettings("lyrics", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Audio Visualiser"
                    iconName: "graphic_eq"
                    isAdded: MatusConfig.visualiser.enabled
                    subPageIdx: 14
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("visualiser")
                    onOpenSettings: root.openWidgetSettings("visualiser", subPageIdx)
                }

                Repeater {
                    model: root._spacerCount(4)

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                    }
                }
            }
        }
    }

    // Custom & Personal
    MatusDetailConnectedRow {
        tone: root.tone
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
                columns: root.columns
                columnSpacing: Theming.spacingMd
                rowSpacing: Theming.spacingLg

                BackgroundWidgetTile {
                    name: "At a Glance"
                    iconName: "dashboard"
                    isAdded: MatusConfig.backgroundWidgets.atAGlance.enabled
                    subPageIdx: 7
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("atAGlance")
                    onOpenSettings: root.openWidgetSettings("atAGlance", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Custom Text"
                    iconName: "title"
                    isAdded: MatusConfig.backgroundWidgets.customText.enabled
                    subPageIdx: 16
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("customText")
                    onOpenSettings: root.openWidgetSettings("customText", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "User Card"
                    iconName: "person"
                    isAdded: MatusConfig.backgroundWidgets.usercard.enabled
                    subPageIdx: 17
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("usercard")
                    onOpenSettings: root.openWidgetSettings("usercard", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Custom Images"
                    iconName: "image"
                    subtitle: (MatusConfig.backgroundWidgets.customImage.images || []).length > 0 ? ((MatusConfig.backgroundWidgets.customImage.images || []).length + " pinned") : ""
                    isAdded: MatusConfig.backgroundWidgets.customImage.enabled && (MatusConfig.backgroundWidgets.customImage.images || []).length > 0
                    subPageIdx: 15
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("customImage")
                    onOpenSettings: root.openWidgetSettings("customImage", subPageIdx)
                }

                BackgroundWidgetTile {
                    name: "Stickers"
                    iconName: "note"
                    subtitle: (MatusConfig.backgroundWidgets.sticker.stickers || []).length > 0 ? ((MatusConfig.backgroundWidgets.sticker.stickers || []).length + " pinned") : ""
                    isAdded: MatusConfig.backgroundWidgets.sticker.enabled && (MatusConfig.backgroundWidgets.sticker.stickers || []).length > 0
                    subPageIdx: 18
                    tone: root.tone
                    onToggleAdded: root._toggleWidget("sticker")
                    onOpenSettings: root.openWidgetSettings("sticker", subPageIdx)
                }

                Repeater {
                    model: root._spacerCount(5)

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                    }
                }
            }
        }
    }

    // Remove All Widgets
    MatusConnectedRow {
        last: true
        tone: root.tone
        interactive: false
        active: true
        iconName: "layers_clear"
        title: "Remove all widgets"
        subtitle: "Fully clears the desktop canvas for a clean slate. Re-add widgets individually at any time."

        rightChildren: [
            MatusConnectedButton {
                tone: root.tone
                model: [
                    {
                        "text": "Remove all"
                    }
                ]
                currentIndex: -1
                onSelected: removeAllPopup.show()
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
        onConfirmed: root._removeAllWidgets()
    }
}

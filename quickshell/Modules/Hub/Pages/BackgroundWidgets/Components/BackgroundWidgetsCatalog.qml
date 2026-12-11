pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Rows

// Shared background-widget category lists + "Remove all widgets" row (Hub + EditModeDrawer), driven by MatusWidgetRegistry
ColumnLayout {
    id: root

    property var tone: null

    readonly property bool confirmOpen: removeAllPopup.isOpen

    readonly property var _categories: {
        var out = []
        var seen = {}
        for (var i = 0; i < MatusWidgetRegistry.entries.length; i++) {
            var cat = MatusWidgetRegistry.entries[i].category
            if (!seen[cat]) {
                seen[cat] = true
                out.push({
                    "name": cat,
                    "icon": root._categoryIcon(cat)
                })
            }
        }
        return out
    }

    signal openWidgetSettings(string registryId, int subPageIdx)

    function _categoryIcon(category) {
        var icons = {
            "Clocks": "schedule",
            "Weather": "partly_cloudy_day",
            "Calendar": "calendar_month",
            "Media": "music_note",
            "Productivity": "checklist",
            "System": "memory",
            "Custom & Personal": "palette",
            "Images": "image"
        }
        return icons[category] || ""
    }

    function _entriesForCategory(category) {
        var out = []
        for (var i = 0; i < MatusWidgetRegistry.entries.length; i++) {
            if (MatusWidgetRegistry.entries[i].category === category && MatusWidgetRegistry.entries[i].id !== "customImage")
                out.push(MatusWidgetRegistry.entries[i])
        }
        return out
    }

    function _toggleWidget(id) {
        if (MatusEditMode.active) {
            MatusEditMode.toggleWidget(id)
            return
        }
        var node = MatusWidgetRegistry.configNode(id)
        if (!node)
            return
        var listKey = MatusWidgetRegistry.arrayListKey(id)
        if (listKey !== "") {
            var existing = node[listKey] || []
            if (existing.length === 0) {
                var seed = MatusWidgetRegistry.defaultArrayEntry(id)
                if (!seed)
                    return
                node[listKey] = [seed]
                node.enabled = true
                MatusLogger.log("Set", id + " added to desktop")
                return
            }
            node.enabled = !node.enabled
            MatusLogger.log("Set", id + " enabled: " + node.enabled)
            return
        }
        node.enabled = !node.enabled
        MatusLogger.log("Set", id + " enabled: " + node.enabled)
    }

    function _shapeImageCount(shape) {
        var count = 0
        var images = MatusConfig.backgroundWidgets.customImage.images || []
        for (var i = 0; i < images.length; i++) {
            if ((images[i].shape || "Rounded") === shape)
                count++
        }
        return count
    }

    function _addShapeImage(shape) {
        if (MatusEditMode.active) {
            MatusEditMode.addCustomImage(shape)
            return
        }
        var node = MatusConfig.backgroundWidgets.customImage
        var seed = MatusWidgetRegistry.defaultArrayEntry("customImage", shape)
        if (!seed)
            return
        node.images = (node.images || []).concat([seed])
        node.enabled = true
        MatusLogger.log("Set", "Custom image added (" + shape + ")")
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

    spacing: Math.round(2 * Theming.spacingMultiplier)

    Connections {
        function onActiveChanged() {
            if (!MatusEditMode.active && removeAllPopup.isOpen)
                removeAllPopup.close()
        }

        function onCancelConfirmRequested() {
            if (removeAllPopup.isOpen)
                removeAllPopup.close()
        }

        target: MatusEditMode
    }

    Repeater {
        model: root._categories

        delegate: MatusDetailConnectedRow {
            id: catRow

            required property var modelData
            required property int index

            first: index === 0
            tone: root.tone
            iconName: modelData.icon
            title: modelData.name

            Item {
                width: parent ? parent.width : 0
                implicitHeight: catList.implicitHeight + Theming.spacingXs + Theming.spacingMd

                ColumnLayout {
                    id: catList

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: Theming.spacingMd
                    anchors.rightMargin: Theming.spacingMd
                    anchors.topMargin: Theming.spacingXs
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    Repeater {
                        id: catEntries

                        model: root._entriesForCategory(catRow.modelData.name)

                        delegate: BackgroundWidgetTile {
                            required property var modelData
                            required property int index

                            first: index === 0
                            last: index === catEntries.count - 1
                            name: modelData.name
                            iconName: modelData.icon
                            widgetSubtitle: modelData.id === "sticker" ? ((MatusConfig.backgroundWidgets.sticker.stickers || []).length > 0 ? ((MatusConfig.backgroundWidgets.sticker.stickers || []).length + " pinned") : "") : ""
                            isAdded: MatusWidgetRegistry.isEnabled(modelData.id)
                            subPageIdx: modelData.subPageIdx
                            tone: root.tone
                            onToggleAdded: root._toggleWidget(modelData.id)
                            onOpenSettings: root.openWidgetSettings(modelData.id, modelData.subPageIdx)
                        }
                    }

                    // Material shapes: each row pins a new custom image in that shape
                    Repeater {
                        model: catRow.modelData.name === "Images" ? MatusWidgetRegistry.imageShapes : []

                        delegate: Item {
                            id: shapeRow

                            required property var modelData
                            required property int index

                            readonly property int _shapeCount: root._shapeImageCount(modelData.value)

                            Layout.fillWidth: true
                            implicitHeight: shapeTile.implicitHeight

                            BackgroundWidgetTile {
                                id: shapeTile

                                anchors.fill: parent
                                first: shapeRow.index === 0
                                last: shapeRow.index === MatusWidgetRegistry.imageShapes.length - 1
                                name: shapeRow.modelData.text
                                iconName: "image"
                                widgetSubtitle: "Click to add an image in this shape"
                                chipLabel: shapeRow._shapeCount.toString()
                                isAdded: shapeRow._shapeCount > 0
                                subPageIdx: 15
                                tone: root.tone
                                onToggleAdded: root._addShapeImage(shapeRow.modelData.value)
                                onOpenSettings: root.openWidgetSettings("customImage", 15)
                            }
                        }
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

    // Destructive-canvas-clear confirmation (hidden holder avoids extra ColumnLayout gap)
    Item {
        visible: false

        MatusConfirmPopup {
            id: removeAllPopup

            bar: ({
                    "screen": QsWindow.window ? QsWindow.window.screen : Quickshell.screens[0]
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
}

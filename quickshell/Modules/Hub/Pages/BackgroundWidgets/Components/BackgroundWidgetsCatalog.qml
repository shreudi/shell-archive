pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Rows

// Background-widget category sections with shared live-preview cards, driven by
// MatusWidgetRegistry. The edit-mode drawer renders the same cards in its subpages.
ColumnLayout {
    id: root

    property var tone: null

    readonly property var _categories: {
        var out = []
        var seen = {}
        for (var i = 0; i < MatusWidgetRegistry.entries.length; i++) {
            var cat = MatusWidgetRegistry.entries[i].category
            if (!seen[cat]) {
                seen[cat] = true
                out.push({
                    "name": cat,
                    "icon": previewCatalog.categoryIcon(cat)
                })
            }
        }
        return out
    }

    signal openWidgetSettings(string registryId, int subPageIdx)

    function _entriesForCategory(category) {
        var out = []
        for (var i = 0; i < MatusWidgetRegistry.entries.length; i++) {
            if (MatusWidgetRegistry.entries[i].category === category && MatusWidgetRegistry.entries[i].id !== "customImage")
                out.push(MatusWidgetRegistry.entries[i])
        }
        return out
    }

    function _toggleWidget(id) {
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
        var node = MatusConfig.backgroundWidgets.customImage
        var seed = MatusWidgetRegistry.defaultArrayEntry("customImage", shape)
        if (!seed)
            return
        node.images = (node.images || []).concat([seed])
        node.enabled = true
        MatusLogger.log("Set", "Custom image added (" + shape + ")")
    }

    function _removeAllWidgets() {
        var entries = MatusWidgetRegistry.entries
        for (var i = 0; i < entries.length; i++) {
            var node = MatusWidgetRegistry.configNode(entries[i].id)
            if (node)
                node.enabled = false
        }
        MatusLogger.log("Set", "Removed all background widgets")
    }

    spacing: Math.round(2 * Theming.spacingMultiplier)

    BackgroundWidgetPreviewCatalog {
        id: previewCatalog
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
                implicitHeight: catCol.implicitHeight + Theming.spacingXs + Theming.spacingMd

                ColumnLayout {
                    id: catCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: Theming.spacingMd
                    anchors.rightMargin: Theming.spacingMd
                    anchors.topMargin: Theming.spacingXs
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    // Widget preview cards
                    GridLayout {
                        visible: catEntries.count > 0
                        Layout.fillWidth: true
                        columns: width > Math.round(620 * Theming.paddingMultiplier) ? 2 : 1
                        columnSpacing: Math.round(10 * Theming.spacingMultiplier)
                        rowSpacing: Math.round(10 * Theming.spacingMultiplier)

                        Repeater {
                            id: catEntries

                            model: root._entriesForCategory(catRow.modelData.name)

                            delegate: BackgroundWidgetCard {
                                required property var modelData

                                entry: modelData
                                catalog: previewCatalog
                                previewsLive: true
                                subtitle: modelData.id === "sticker" ? (((MatusConfig.backgroundWidgets.sticker.stickers || []).length > 0) ? (((MatusConfig.backgroundWidgets.sticker.stickers || []).length) + " pinned") : "") : ""
                                onToggleRequested: root._toggleWidget(modelData.id)
                                onSettingsRequested: root.openWidgetSettings(modelData.id, modelData.subPageIdx)
                            }
                        }
                    }

                    // Material shapes: each card pins a new custom image in that shape
                    GridLayout {
                        visible: catRow.modelData.name === "Images"
                        Layout.fillWidth: true
                        columns: width > Math.round(620 * Theming.paddingMultiplier) ? 3 : 2
                        columnSpacing: Math.round(10 * Theming.spacingMultiplier)
                        rowSpacing: Math.round(10 * Theming.spacingMultiplier)

                        Repeater {
                            model: catRow.modelData.name === "Images" ? MatusWidgetRegistry.imageShapes : []

                            delegate: BackgroundWidgetShapeCard {
                                required property var modelData

                                shapeValue: modelData.value
                                shapeText: modelData.text
                                count: root._shapeImageCount(modelData.value)
                                catalog: previewCatalog
                                previewsLive: true
                                onAddRequested: root._addShapeImage(shapeValue)
                                onSettingsRequested: root.openWidgetSettings("customImage", 15)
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

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Local State ---
    readonly property var entries: MatusConfig.backgroundWidgets.sticker.stickers || []
    property int idCounter: 0

    // --- Functions ---
    function entryFileName(entry) {
        var p = entry.path || ""
        return p !== "" ? p.split("/").pop() : "No image selected (showing placeholder)"
    }

    function commitEntry(id, patch) {
        var arr = (MatusConfig.backgroundWidgets.sticker.stickers || []).slice()
        for (let i = 0; i < arr.length; i++) {
            if (arr[i].id === id)
                arr[i] = Object.assign({}, arr[i], patch)
        }
        MatusConfig.backgroundWidgets.sticker.stickers = arr
    }

    function addEntry(path) {
        var arr = (MatusConfig.backgroundWidgets.sticker.stickers || []).slice()
        root.idCounter++
        arr.push({
            id: Date.now().toString(36) + "_" + root.idCounter.toString(36),
            path: path || "",
            size: 200,
            outlineWidth: 8,
            glowColor: "white",
            x: -1,
            y: -1
        })
        MatusConfig.backgroundWidgets.sticker.stickers = arr
        MatusConfig.backgroundWidgets.sticker.enabled = true
        MatusLogger.log("Set", "Sticker added")
    }

    function removeEntry(id) {
        var remaining = (MatusConfig.backgroundWidgets.sticker.stickers || []).filter(e => e.id !== id)
        MatusConfig.backgroundWidgets.sticker.stickers = remaining
        if (remaining.length === 0)
            MatusConfig.backgroundWidgets.sticker.enabled = false
        MatusLogger.log("Set", "Sticker removed")
    }

    function browseFor(entry) {
        MatusYadService.pick({
            title: "Select Sticker Image",
            fileFilter: "Images | *.png *.svg *.webp *.gif",
            preview: true
        }, function (path) {
            if (path && path !== "") {
                if (entry)
                    root.commitEntry(entry.id, {
                        path: path
                    })
                else
                    root.addEntry(path)
                MatusLogger.log("Set", "Sticker path: " + path)
            }
        })
    }

    // --- Bindings ---
    title: "Sticker Settings"
    isSubPage: true

    // --- Configuration Rows ---
    HubSectionHeader {
        first: true
        text: "Configuration"
    }

    MatusToggleRow {
        first: true
        last: root.entries.length === 0
        iconName: "visibility"
        title: "Stickers on desktop"
        subtitle: "Display stickers on your desktop wallpaper"
        active: MatusConfig.backgroundWidgets.sticker.enabled
        checked: MatusConfig.backgroundWidgets.sticker.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.sticker.enabled = !MatusConfig.backgroundWidgets.sticker.enabled
            MatusLogger.log("Set", "Stickers enabled: " + MatusConfig.backgroundWidgets.sticker.enabled)
        }
    }

    MatusConnectedRow {
        visible: root.entries.length > 0
        first: false
        last: true
        interactive: false
        iconName: "auto_awesome"
        title: "Add sticker"
        subtitle: "Browse for a picture to pin as a desktop sticker"
        active: true

        rightChildren: [
            MatusButton {
                size: MatusButton.Size.S
                text: "Add Sticker"
                iconName: "add"
                showIcon: true
                onClicked: root.browseFor(null)
            }
        ]
    }

    // --- Stickers List ---
    HubSectionHeader {
        first: false
        text: "Stickers (" + root.entries.length + ")"
    }

    // Empty state card
    Rectangle {
        visible: root.entries.length === 0
        Layout.fillWidth: true
        implicitHeight: Math.round(140 * Theming.paddingMultiplier)
        radius: Theming.radiusLg
        color: root.tone ? root.tone.row : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        Column {
            anchors.centerIn: parent
            spacing: Theming.spacingSm

            MatusIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: Math.round(40 * Theming.fontMultiplier)
                text: "auto_awesome"
                color: root.tone ? root.tone.acc : Theming.primary
            }

            MatusText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "No stickers pinned to desktop"
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.Medium
                color: Theming.surfaceVariantOn
            }

            MatusButton {
                anchors.horizontalCenter: parent.horizontalCenter
                size: MatusButton.Size.S
                text: "Add Sticker"
                iconName: "add"
                onClicked: root.browseFor(null)
            }
        }
    }

    // Dynamic Sticker Cards
    Repeater {
        model: ScriptModel {
            objectProp: "id"
            values: root.entries
        }

        delegate: Rectangle {
            id: entryCard

            required property var modelData
            required property int index

            Layout.fillWidth: true
            Layout.topMargin: Theming.spacingMd
            implicitHeight: cardCol.implicitHeight + Math.round(24 * Theming.paddingMultiplier)
            radius: Theming.radiusLg
            color: root.tone ? root.tone.row : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

            ColumnLayout {
                id: cardCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                spacing: Theming.spacingMd

                // Header row: thumbnail with glow, filename, browse, delete
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theming.spacingMd

                    // Thumbnail box
                    ClippingRectangle {
                        Layout.preferredWidth: Math.round(48 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(48 * Theming.paddingMultiplier)
                        radius: Math.round(8 * Theming.radiusMultiplier)
                        color: Theming.surfaceContainerHigh

                        Image {
                            id: thumbImg

                            anchors.fill: parent
                            anchors.margins: 4
                            source: (entryCard.modelData.path && entryCard.modelData.path !== "") ? (entryCard.modelData.path.startsWith("/") ? "file://" + entryCard.modelData.path : entryCard.modelData.path) : ""
                            fillMode: Image.PreserveAspectFit
                            cache: false
                            sourceSize: Qt.size(96, 96)
                            visible: entryCard.modelData.path && entryCard.modelData.path !== ""
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            visible: !entryCard.modelData.path || entryCard.modelData.path === ""
                            text: "auto_awesome"
                            color: root.tone ? root.tone.acc : Theming.primary
                            font.pixelSize: Math.round(24 * Theming.fontMultiplier)
                        }
                    }

                    // Metadata
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        MatusText {
                            Layout.fillWidth: true
                            text: root.entryFileName(entryCard.modelData)
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: (entryCard.modelData.size || 200) + "px · " + (entryCard.modelData.outlineWidth !== undefined ? entryCard.modelData.outlineWidth : 8) + "px glow"
                            size: Theming.fontSizeSmall
                            color: Theming.surfaceVariantOn
                        }
                    }

                    // Browse image button
                    MatusButton {
                        Layout.alignment: Qt.AlignVCenter
                        size: MatusButton.Size.S
                        text: "Browse"
                        iconName: "folder_open"
                        onClicked: root.browseFor(entryCard.modelData)
                    }

                    // Delete button
                    MatusIconButton {
                        Layout.alignment: Qt.AlignVCenter
                        buttonSize: Theming.iconCircleSize
                        iconSize: Theming.iconSizeSm
                        iconName: "delete"
                        iconColor: Theming.error
                        onClicked: root.removeEntry(entryCard.modelData.id)
                    }
                }

                // Connected group: sizing + glow rows (Hub contentCol spacing)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    // Sizing slider
                    MatusSliderRow {
                        id: sizeSlider

                        Layout.fillWidth: true
                        first: true
                        last: false
                        connected: false
                        title: "Sticker size"
                        subtitle: "Dimensions of this sticker on the desktop canvas"
                        iconName: "photo_size_select_large"
                        sliderVariant: MatusSlider.Variant.XXS
                        updateOnRelease: true
                        value: entryCard.modelData.size !== undefined ? entryCard.modelData.size : 200
                        minValue: 60
                        maxValue: 400
                        unit: " px"
                        defaultValue: 200
                        onSliderValueChanged: function (newVal) {
                            root.commitEntry(entryCard.modelData.id, {
                                size: newVal
                            })
                        }
                        onResetClicked: {
                            root.commitEntry(entryCard.modelData.id, {
                                size: 200
                            })
                            sizeSlider.value = Qt.binding(function () {
                                return entryCard.modelData.size !== undefined ? entryCard.modelData.size : 200
                            })
                            MatusLogger.log("Set", "Sticker size reset to 200px")
                        }
                    }

                    // Outline glow slider
                    MatusSliderRow {
                        id: glowWidthSlider

                        Layout.fillWidth: true
                        first: false
                        last: false
                        connected: false
                        title: "Outline glow width"
                        subtitle: "Silhouette glow around sticker edges"
                        iconName: "contrast"
                        sliderVariant: MatusSlider.Variant.XXS
                        updateOnRelease: true
                        value: entryCard.modelData.outlineWidth !== undefined ? entryCard.modelData.outlineWidth : 8
                        minValue: 0
                        maxValue: 24
                        unit: " px"
                        defaultValue: 8
                        onSliderValueChanged: function (newVal) {
                            root.commitEntry(entryCard.modelData.id, {
                                outlineWidth: newVal
                            })
                        }
                        onResetClicked: {
                            root.commitEntry(entryCard.modelData.id, {
                                outlineWidth: 8
                            })
                            glowWidthSlider.value = Qt.binding(function () {
                                return entryCard.modelData.outlineWidth !== undefined ? entryCard.modelData.outlineWidth : 8
                            })
                            MatusLogger.log("Set", "Sticker outline glow width reset to 8px")
                        }
                    }

                    // Glow colour selector
                    MatusConnectedRow {
                        Layout.fillWidth: true
                        first: false
                        last: false
                        interactive: false
                        iconName: "invert_colors"
                        title: "Glow colour"
                        subtitle: "Colour of the glow silhouette"
                        active: true

                        rightChildren: [
                            MatusConnectedButton {
                                mode: MatusConnectedButton.Mode.TextOnly
                                model: ["Black", "White", "Primary"]
                                currentIndex: entryCard.modelData.glowColor === "black" ? 0 : entryCard.modelData.glowColor === "primary" ? 2 : 1
                                onSelected: function (index) {
                                    const colour = index === 0 ? "black" : index === 2 ? "primary" : "white"
                                    root.commitEntry(entryCard.modelData.id, {
                                        glowColor: colour
                                    })
                                    MatusLogger.log("Set", "Sticker glow colour: " + colour)
                                }
                            }
                        ]
                    }

                    // Scale slider
                    MatusSliderRow {
                        id: scaleSlider

                        Layout.fillWidth: true
                        first: false
                        last: true
                        connected: false
                        title: "Scale"
                        subtitle: "Visual scale percentage on desktop canvas"
                        iconName: "aspect_ratio"
                        sliderVariant: MatusSlider.Variant.XXS
                        updateOnRelease: true
                        value: Math.round(((entryCard.modelData.scale !== undefined && entryCard.modelData.scale > 0) ? entryCard.modelData.scale : 1.0) * 100)
                        minValue: 50
                        maxValue: 200
                        unit: "%"
                        defaultValue: 100
                        onSliderValueChanged: function (newVal) {
                            root.commitEntry(entryCard.modelData.id, {
                                scale: newVal / 100
                            })
                        }
                        onResetClicked: {
                            root.commitEntry(entryCard.modelData.id, {
                                scale: 1.0
                            })
                            scaleSlider.value = Qt.binding(function () {
                                return Math.round(((entryCard.modelData.scale !== undefined && entryCard.modelData.scale > 0) ? entryCard.modelData.scale : 1.0) * 100)
                            })
                            MatusLogger.log("Set", "Sticker scale reset to 100%")
                        }
                    }
                }
            }
        }
    }
}

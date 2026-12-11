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
    readonly property var shapeModel: MatusWidgetRegistry.imageShapes
    readonly property var entries: MatusConfig.backgroundWidgets.customImage.images || []
    property int idCounter: 0

    // --- Functions ---
    // Legacy shapes removed from the curated list stay selectable as-is instead of falling back to index 0
    function _shapeModelFor(shape) {
        var s = shape || "Rounded"
        for (var i = 0; i < root.shapeModel.length; i++) {
            if (root.shapeModel[i].value === s)
                return root.shapeModel
        }
        return root.shapeModel.concat([
            {
                "value": s,
                "text": s + " (legacy)"
            }
        ])
    }

    function _shapeIndexFor(shape, model) {
        var s = shape || "Rounded"
        for (var i = 0; i < model.length; i++) {
            if (model[i].value === s)
                return i
        }
        return 0
    }

    function entryFileName(entry) {
        var p = entry.path || ""
        return p !== "" ? p.split("/").pop() : "No image selected (showing placeholder)"
    }

    function commitEntry(id, patch) {
        var arr = (MatusConfig.backgroundWidgets.customImage.images || []).slice()
        for (let i = 0; i < arr.length; i++) {
            if (arr[i].id === id)
                arr[i] = Object.assign({}, arr[i], patch)
        }
        MatusConfig.backgroundWidgets.customImage.images = arr
    }

    function addEntry(path, shape) {
        var arr = (MatusConfig.backgroundWidgets.customImage.images || []).slice()
        root.idCounter++
        arr.push({
            id: Date.now().toString(36) + "_" + root.idCounter.toString(36),
            path: path || "",
            size: 200,
            shape: shape || "Rounded",
            cornerRadius: 24,
            x: -1,
            y: -1
        })
        MatusConfig.backgroundWidgets.customImage.images = arr
        MatusConfig.backgroundWidgets.customImage.enabled = true
        MatusLogger.log("Set", "Custom image added")
    }

    function removeEntry(id) {
        var remaining = (MatusConfig.backgroundWidgets.customImage.images || []).filter(e => e.id !== id)
        MatusConfig.backgroundWidgets.customImage.images = remaining
        if (remaining.length === 0)
            MatusConfig.backgroundWidgets.customImage.enabled = false
        MatusLogger.log("Set", "Custom image removed")
    }

    function browseFor(entry) {
        MatusYadService.pick({
            title: "Select Widget Image",
            fileFilter: "Images | *.png *.jpg *.jpeg *.webp *.avif *.bmp *.gif *.tiff *.tif",
            preview: true
        }, function (path) {
            if (path && path !== "") {
                if (entry)
                    root.commitEntry(entry.id, {
                        path: path
                    })
                else
                    root.addEntry(path)
                MatusLogger.log("Set", "Custom image path: " + path)
            }
        })
    }

    // --- Bindings ---
    title: "Custom Images Settings"
    isSubPage: true

    // --- Configuration Rows ---
    HubSectionHeader {
        first: true
        text: "Configuration"
    }

    MatusToggleRow {
        configKey: "backgroundWidgets.customImage.enabled"
        iconName: "visibility"
        title: "Custom images on desktop"
        subtitle: "Display pinned photos on your desktop wallpaper"
        active: MatusConfig.backgroundWidgets.customImage.enabled
        checked: MatusConfig.backgroundWidgets.customImage.enabled
    }

    MatusConnectedRow {
        visible: root.entries.length > 0
        interactive: false
        iconName: "add_photo_alternate"
        title: "Add pinned image"
        subtitle: "Pin a new photo to the desktop canvas"
        active: true

        rightChildren: [
            MatusButton {
                size: MatusButton.Size.S
                text: "Add Image"
                iconName: "add"
                showIcon: true
                onClicked: root.browseFor(null)
            }
        ]
    }

    // --- Pinned Images List ---
    HubSectionHeader {
        text: "Pinned Images (" + root.entries.length + ")"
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
                text: "collections"
                color: root.tone ? root.tone.acc : Theming.primary
            }

            MatusText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "No images pinned to desktop"
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.Medium
                color: Theming.surfaceVariantOn
            }

            MatusButton {
                anchors.horizontalCenter: parent.horizontalCenter
                size: MatusButton.Size.S
                text: "Add Image"
                iconName: "add"
                onClicked: root.browseFor(null)
            }
        }
    }

    // Dynamic Image Cards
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

                // Header row: thumbnail preview, filename, shape selector, browse, delete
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
                            anchors.fill: parent
                            source: (entryCard.modelData.path && entryCard.modelData.path !== "") ? (entryCard.modelData.path.startsWith("/") ? "file://" + entryCard.modelData.path : entryCard.modelData.path) : ""
                            fillMode: Image.PreserveAspectCrop
                            cache: false
                            sourceSize: Qt.size(96, 96)
                            visible: entryCard.modelData.path && entryCard.modelData.path !== ""
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            visible: !entryCard.modelData.path || entryCard.modelData.path === ""
                            text: "add_photo_alternate"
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
                            text: (entryCard.modelData.size || 200) + "px · " + (entryCard.modelData.shape || "Rounded")
                            size: Theming.fontSizeSmall
                            color: Theming.surfaceVariantOn
                        }
                    }

                    // Shape selector
                    MatusSplitButton {
                        Layout.alignment: Qt.AlignVCenter
                        mode: MatusSplitButton.Mode.TextOnly
                        model: root._shapeModelFor(entryCard.modelData.shape)
                        currentIndex: root._shapeIndexFor(entryCard.modelData.shape, root._shapeModelFor(entryCard.modelData.shape))
                        onSelected: function (idx) {
                            root.commitEntry(entryCard.modelData.id, {
                                shape: root._shapeModelFor(entryCard.modelData.shape)[idx].value
                            })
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

                // Sizing slider
                MatusSliderRow {
                    id: sizeSlider

                    Layout.fillWidth: true
                    first: true
                    last: false
                    connected: false
                    title: "Image size"
                    subtitle: "Dimensions of this photo on the desktop canvas"
                    iconName: "photo_size_select_large"
                    updateOnRelease: true
                    value: entryCard.modelData.size !== undefined ? entryCard.modelData.size : 200
                    minValue: 80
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
                        MatusLogger.log("Set", "Custom image size reset to 200px")
                    }
                }

                // Corner radius slider (when shape is Rounded)
                MatusSliderRow {
                    id: radiusSlider

                    Layout.fillWidth: true
                    visible: (entryCard.modelData.shape || "Rounded") === "Rounded"
                    first: false
                    last: false
                    connected: false
                    title: "Corner radius"
                    subtitle: "Soft corner curvature on the natural shape"
                    iconName: "rounded_corner"
                    updateOnRelease: true
                    value: entryCard.modelData.cornerRadius !== undefined ? entryCard.modelData.cornerRadius : 24
                    minValue: 0
                    maxValue: 64
                    unit: " px"
                    defaultValue: 24
                    onSliderValueChanged: function (newVal) {
                        root.commitEntry(entryCard.modelData.id, {
                            cornerRadius: newVal
                        })
                    }
                    onResetClicked: {
                        root.commitEntry(entryCard.modelData.id, {
                            cornerRadius: 24
                        })
                        radiusSlider.value = Qt.binding(function () {
                            return entryCard.modelData.cornerRadius !== undefined ? entryCard.modelData.cornerRadius : 24
                        })
                        MatusLogger.log("Set", "Custom image corner radius reset to 24px")
                    }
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
                        MatusLogger.log("Set", "Custom image scale reset to 100%")
                    }
                }
            }
        }
    }
}

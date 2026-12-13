pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Shapes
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

    function _shapeTextFor(shape) {
        var model = root._shapeModelFor(shape)
        return model[root._shapeIndexFor(shape, model)].text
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
    MatusConnectedRect {
        id: emptyState

        visible: root.entries.length === 0
        Layout.fillWidth: true
        implicitHeight: Math.round(140 * Theming.paddingMultiplier)
        connected: false
        standaloneRadius: Theming.radiusLg

        Column {
            anchors.centerIn: parent
            spacing: Theming.spacingSm

            MatusIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: Math.round(40 * Theming.fontMultiplier)
                text: "collections"
                color: emptyState.effTone ? emptyState.effTone.acc : Theming.primary
            }

            MatusText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "No images pinned to desktop"
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.Medium
                color: emptyState.effTone ? emptyState.effTone.on : Theming.surfaceOn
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

        delegate: ColumnLayout {
            id: entryCard

            required property var modelData
            required property int index

            Layout.fillWidth: true
            Layout.topMargin: Theming.spacingMd
            spacing: Math.round(2 * Theming.spacingMultiplier)

            // Header segment: thumbnail preview, filename, browse, delete
            MatusConnectedRect {
                id: entryHeader

                Layout.fillWidth: true
                first: true
                implicitHeight: headerRow.implicitHeight + Math.round(24 * Theming.paddingMultiplier)

                RowLayout {
                    id: headerRow

                    anchors.fill: parent
                    anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                    spacing: Theming.spacingMd

                    // Thumbnail masked by the entry's real shape (Rounded stays a plain round-rect)
                    ClippingRectangle {
                        Layout.preferredWidth: Math.round(48 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(48 * Theming.paddingMultiplier)
                        visible: (entryCard.modelData.shape || "Rounded") === "Rounded"
                        radius: Theming.radiusSm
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
                            color: entryHeader.effTone ? entryHeader.effTone.acc : Theming.primary
                            font.pixelSize: Math.round(24 * Theming.fontMultiplier)
                        }
                    }

                    // Loader-gated like CustomImageWidget so Rounded entries never allocate the shape mask
                    Loader {
                        Layout.preferredWidth: Math.round(48 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(48 * Theming.paddingMultiplier)
                        active: (entryCard.modelData.shape || "Rounded") !== "Rounded"

                        sourceComponent: Component {
                            ClippingMaterialShape {
                                anchors.fill: parent
                                shape: entryCard.modelData.shape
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
                                    color: entryHeader.effTone ? entryHeader.effTone.acc : Theming.primary
                                    font.pixelSize: Math.round(24 * Theming.fontMultiplier)
                                }
                            }
                        }
                    }

                    // Filename
                    MatusText {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: root.entryFileName(entryCard.modelData)
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Medium
                        color: entryHeader.effTone ? entryHeader.effTone.on : Theming.surfaceOn
                        elide: Text.ElideRight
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
                        bgColor: entryHeader.effTone ? entryHeader.effTone.bg : Theming.surfaceContainerHighest
                        iconColor: entryHeader.effTone ? entryHeader.effTone.on : Theming.surfaceOn
                        hoverColor: Theming.errorContainer
                        hoverIconColor: Theming.errorContainerOn
                        onClicked: root.removeEntry(entryCard.modelData.id)
                    }
                }
            }

            // Shape picker grid
            MatusConnectedRect {
                id: shapeSegment

                Layout.fillWidth: true
                implicitHeight: shapeCol.implicitHeight + Math.round(24 * Theming.paddingMultiplier)

                ColumnLayout {
                    id: shapeCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    RowLayout {
                        Layout.fillWidth: true

                        MatusIcon {
                            Layout.alignment: Qt.AlignVCenter
                            text: "shapes"
                            color: shapeSegment.effTone ? shapeSegment.effTone.acc : Theming.primary
                            font.pixelSize: Theming.iconSizeSm
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignVCenter
                            text: "Shape"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Medium
                            color: shapeSegment.effTone ? shapeSegment.effTone.on : Theming.surfaceOn
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignVCenter
                            text: root._shapeTextFor(entryCard.modelData.shape)
                            size: Theming.fontSizeSmall
                            color: shapeSegment.effTone ? Theming.withAlpha(shapeSegment.effTone.on, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 6
                        columnSpacing: Math.round(6 * Theming.paddingMultiplier)
                        rowSpacing: Math.round(6 * Theming.paddingMultiplier)

                        Repeater {
                            model: root._shapeModelFor(entryCard.modelData.shape)

                            delegate: Item {
                                id: shapeTile

                                required property var modelData
                                required property int index

                                readonly property bool _selected: shapeTile.modelData.value === (entryCard.modelData.shape || "Rounded")
                                readonly property color _tileBg: shapeTile._selected ? (shapeSegment.effTone ? shapeSegment.effTone.acc : Theming.primary) : (shapeSegment.effTone ? shapeSegment.effTone.well : Theming.surfaceContainerHigh)
                                readonly property color _tileFg: shapeTile._selected ? (shapeSegment.effTone ? shapeSegment.effTone.accOn : Theming.primaryOn) : (shapeSegment.effTone ? shapeSegment.effTone.on : Theming.surfaceOn)

                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(56 * Theming.paddingMultiplier)

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theming.radiusSm
                                    color: shapeTile._tileBg
                                }

                                // Rounded is a plain rect, not a MaterialShape name
                                Rectangle {
                                    visible: shapeTile.modelData.value === "Rounded"
                                    anchors.centerIn: parent
                                    width: Math.round(38 * Theming.paddingMultiplier)
                                    height: width
                                    radius: Math.round(10 * Theming.paddingMultiplier)
                                    color: shapeTile._tileFg
                                }

                                MaterialShape {
                                    visible: shapeTile.modelData.value !== "Rounded"
                                    anchors.centerIn: parent
                                    width: Math.round(38 * Theming.paddingMultiplier)
                                    height: width
                                    shapeString: shapeTile.modelData.value
                                    color: shapeTile._tileFg
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theming.radiusSm
                                    color: tileArea.containsMouse ? Theming.withAlpha(shapeTile._tileFg, Theming.opacityHover) : "transparent"
                                }

                                MatusIcon {
                                    visible: shapeTile._selected
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: Math.round(4 * Theming.paddingMultiplier)
                                    text: "check"
                                    font.pixelSize: Theming.iconSizeSm
                                    color: shapeTile._tileFg
                                }

                                MouseArea {
                                    id: tileArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.commitEntry(entryCard.modelData.id, {
                                        shape: shapeTile.modelData.value
                                    })
                                }
                            }
                        }
                    }
                }
            }

            // Sizing slider
            MatusSliderRow {
                id: sizeSlider

                Layout.fillWidth: true
                connected: true
                mode: MatusSliderRow.Mode.Title
                title: "Image size"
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
                connected: true
                mode: MatusSliderRow.Mode.Title
                title: "Corner radius"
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
                last: true
                connected: true
                mode: MatusSliderRow.Mode.Title
                title: "Scale"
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

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.Hub.Components

// Custom images manage page: the image entry list with per-entry browse,
// shape cycle and delete, plus add. Keeps the main settings page to one row.
HubPageBase {
    id: root

    // --- Local State ---
    readonly property var shapeCycle: ["Rounded", "Cookie4Sided", "Circle", "Pill", "Gem", "Flower", "Heart"]
    readonly property var entries: MatusConfig.backgroundWidgets.customImage.images
    property int idCounter: 0

    // --- Functions ---

    function entryFileName(entry) {
        var p = entry.path || "";
        return p !== "" ? p.split("/").pop() : "No image selected";
    }

    function commitEntry(id, patch) {
        var arr = MatusConfig.backgroundWidgets.customImage.images.slice();
        for (let i = 0; i < arr.length; i++) {
            if (arr[i].id === id)
                arr[i] = Object.assign({}, arr[i], patch);
        }
        MatusConfig.backgroundWidgets.customImage.images = arr;
    }

    function addEntry(path) {
        var arr = MatusConfig.backgroundWidgets.customImage.images.slice();
        root.idCounter++;
        arr.push({
            id: Date.now().toString(36) + "_" + root.idCounter.toString(36),
            path: path || "",
            size: 200,
            shape: "Rounded",
            cornerRadius: 24,
            x: 0,
            y: 0
        });
        MatusConfig.backgroundWidgets.customImage.images = arr;
        MatusLogger.log("Set", "Custom image added");
    }

    function removeEntry(id) {
        MatusConfig.backgroundWidgets.customImage.images = MatusConfig.backgroundWidgets.customImage.images.filter(e => e.id !== id);
        MatusLogger.log("Set", "Custom image removed");
    }

    function browseFor(entry) {
        MatusYadService.pick({
            title: "Select Widget Image",
            fileFilter: "Images | *.png *.jpg *.jpeg *.webp *.avif *.bmp *.gif *.tiff *.tif",
            preview: true
        }, function (path) {
            if (entry)
                commitEntry(entry.id, {
                    path: path
                });
            else
                addEntry(path);
            MatusLogger.log("Set", "Custom image path: " + path);
        });
    }

    // --- Bindings ---

    title: "Custom Images"
    isSubPage: true

    // --- Content ---

    MatusConnectedRow {
        first: true
        last: root.entries.length === 0
        iconName: "add_photo_alternate"
        title: "Add image"
        subtitle: "Browse for a picture to pin on the desktop"
        active: true
        onClicked: root.browseFor(null)
    }

    Repeater {
        model: root.entries

        delegate: Rectangle {
            required property var modelData
            required property int index

            Layout.fillWidth: true
            implicitHeight: entryCol.implicitHeight + Math.round(28 * Theming.paddingMultiplier)
            radius: Theming.radiusLg
            color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.layerTransparency)
            visible: root.entries.length > 0

            ColumnLayout {
                id: entryCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: Math.round(12 * Theming.paddingMultiplier)
                anchors.rightMargin: Math.round(8 * Theming.paddingMultiplier)
                anchors.topMargin: Math.round(14 * Theming.paddingMultiplier)
                spacing: Math.round(8 * Theming.spacingMultiplier)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(8 * Theming.spacingMultiplier)

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0

                        MatusText {
                            Layout.fillWidth: true
                            text: root.entryFileName(modelData)
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: modelData.shape || "Rounded"
                            size: Theming.fontSizeSmallie
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }
                    }

                    MatusSplitButton {
                        Layout.alignment: Qt.AlignVCenter
                        mode: MatusSplitButton.Mode.TextOnly
                        model: root.shapeCycle
                        currentIndex: Math.max(0, root.shapeCycle.indexOf(modelData.shape))
                        onSelected: function (index) {
                            root.commitEntry(modelData.id, {
                                shape: root.shapeCycle[index]
                            });
                        }
                    }

                    MatusButton {
                        Layout.alignment: Qt.AlignVCenter
                        size: MatusButton.Size.S
                        text: "Browse"
                        iconName: "folder_open"
                        showIcon: true
                        onClicked: root.browseFor(modelData)
                    }

                    MatusIconButton {
                        Layout.alignment: Qt.AlignVCenter
                        buttonSize: Theming.iconCircleSize
                        iconSize: Theming.fontSizeNormal
                        iconName: "delete"
                        onClicked: root.removeEntry(modelData.id)
                    }
                }

                MatusStepperRow {
                    Layout.fillWidth: true
                    visible: (modelData.shape || "Rounded") === "Rounded"
                    first: true
                    last: true
                    title: "Corner radius"
                    subtitle: "Soft corners on the natural shape"
                    iconName: "rounded_corner"
                    suffix: "px"
                    value: modelData.cornerRadius || 24
                    from: 0
                    to: 64
                    stepSize: 2
                    onValueModified: function (newValue) {
                        var val = Math.max(0, Math.min(64, Math.round(newValue)));
                        root.commitEntry(modelData.id, {
                            cornerRadius: val
                        });
                    }
                }
            }
        }
    }
}

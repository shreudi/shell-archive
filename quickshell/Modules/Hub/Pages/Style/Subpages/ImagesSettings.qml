pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Image widgets settings — enable toggles and the custom image silhouette.
// Inline section of BackgroundWidgetsSettings (not a sub-page).
Column {
    id: root

    // --- Models ---

    readonly property var shapeModel: [
        {
            "text": "Cookie",
            "value": "Cookie4Sided"
        },
        {
            "text": "Circle",
            "value": "Circle"
        },
        {
            "text": "Pill",
            "value": "Pill"
        },
        {
            "text": "Gem",
            "value": "Gem"
        },
        {
            "text": "Flower",
            "value": "Flower"
        },
        {
            "text": "Heart",
            "value": "Heart"
        }
    ]

    // --- Index helpers ---

    function shapeIndex() {
        var s = MatusConfig.backgroundWidgets.customImage.shape;
        for (let i = 0; i < shapeModel.length; i++) {
            if (shapeModel[i].value === s)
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
        text: "Images"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "image"
        title: "Custom image"
        subtitle: "Drag-and-drop picture in a shape mask"
        active: MatusConfig.backgroundWidgets.customImage.enabled
        checked: MatusConfig.backgroundWidgets.customImage.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.customImage.enabled = !MatusConfig.backgroundWidgets.customImage.enabled;
            MatusLogger.log("Set", "Custom image enabled: " + MatusConfig.backgroundWidgets.customImage.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.customImage.enabled
        first: false
        last: false
        interactive: false
        iconName: "shapes"
        title: "Silhouette"
        subtitle: "Mask shape for the custom image"
        active: true

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.shapeModel
                currentIndex: root.shapeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.customImage.shape = root.shapeModel[index].value;
                    MatusLogger.log("Set", "Custom image shape: " + root.shapeModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.customImage.enabled
        first: false
        last: false
        interactive: false
        iconName: "folder_open"
        title: "Image path"
        subtitle: {
            var p = MatusConfig.backgroundWidgets.customImage.path;
            return p !== "" ? p : "No image selected";
        }
        active: true

        rightChildren: [
            MatusResetButton {
                isModified: MatusConfig.backgroundWidgets.customImage.path !== ""
                onClicked: {
                    MatusConfig.backgroundWidgets.customImage.path = "";
                    MatusLogger.log("Set", "Custom image path cleared");
                }
            },
            MatusButton {
                size: MatusButton.Size.S
                text: "Browse"
                iconName: "folder_open"
                showIcon: true
                onClicked: {
                    MatusYadService.pick({
                        title: "Select Widget Image",
                        fileFilter: "Images | *.png *.jpg *.jpeg *.webp *.avif *.bmp *.gif *.tiff *.tif",
                        preview: true
                    }, function (path) {
                        MatusConfig.backgroundWidgets.customImage.path = path;
                        MatusLogger.log("Set", "Custom image path: " + path);
                    });
                }
            }
        ]
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "photo"
        title: "Sticker"
        subtitle: "Free-floating outlined picture"
        active: MatusConfig.backgroundWidgets.sticker.enabled
        checked: MatusConfig.backgroundWidgets.sticker.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.sticker.enabled = !MatusConfig.backgroundWidgets.sticker.enabled;
            MatusLogger.log("Set", "Sticker enabled: " + MatusConfig.backgroundWidgets.sticker.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.sticker.enabled
        first: false
        last: false
        interactive: false
        iconName: "folder_open"
        title: "Sticker path"
        subtitle: {
            var p = MatusConfig.backgroundWidgets.sticker.path;
            return p !== "" ? p : "No image selected";
        }
        active: true

        rightChildren: [
            MatusResetButton {
                isModified: MatusConfig.backgroundWidgets.sticker.path !== ""
                onClicked: {
                    MatusConfig.backgroundWidgets.sticker.path = "";
                    MatusLogger.log("Set", "Sticker path cleared");
                }
            },
            MatusButton {
                size: MatusButton.Size.S
                text: "Browse"
                iconName: "folder_open"
                showIcon: true
                onClicked: {
                    MatusYadService.pick({
                        title: "Select Sticker Image",
                        fileFilter: "Images | *.png *.svg *.webp *.gif",
                        preview: true
                    }, function (path) {
                        MatusConfig.backgroundWidgets.sticker.path = path;
                        MatusLogger.log("Set", "Sticker path: " + path);
                    });
                }
            }
        ]
    }

    MatusStepperRow {
        visible: MatusConfig.backgroundWidgets.sticker.enabled
        first: false
        last: false
        title: "Outline width"
        subtitle: "White glow outline around the sticker"
        iconName: "contrast"
        suffix: "px"
        value: MatusConfig.backgroundWidgets.sticker.outlineWidth
        from: 0
        to: 24
        stepSize: 1
        onValueModified: function (newValue) {
            var val = Math.max(0, Math.min(24, Math.round(newValue)));
            MatusConfig.backgroundWidgets.sticker.outlineWidth = val;
            MatusLogger.log("Set", "Sticker outline: " + val + "px");
        }
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "swap_horiz"
        title: "Image converter"
        subtitle: "Drop images to batch-convert formats"
        active: MatusConfig.backgroundWidgets.imageConverter.enabled
        checked: MatusConfig.backgroundWidgets.imageConverter.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.imageConverter.enabled = !MatusConfig.backgroundWidgets.imageConverter.enabled;
            MatusLogger.log("Set", "Image converter enabled: " + MatusConfig.backgroundWidgets.imageConverter.enabled);
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Local State ---
    readonly property string stickerPath: MatusConfig.backgroundWidgets.sticker.path
    readonly property bool hasSticker: root.stickerPath !== ""
    readonly property int outlineWidth: MatusConfig.backgroundWidgets.sticker.outlineWidth !== undefined ? MatusConfig.backgroundWidgets.sticker.outlineWidth : 8
    readonly property int stickerSize: MatusConfig.backgroundWidgets.sticker.size !== undefined ? MatusConfig.backgroundWidgets.sticker.size : 200

    // --- Functions ---
    function browseForSticker() {
        MatusYadService.pick({
            title: "Select Sticker Image",
            fileFilter: "Images | *.png *.svg *.webp *.gif",
            preview: true
        }, function (path) {
            if (path && path !== "") {
                MatusConfig.backgroundWidgets.sticker.path = path;
                MatusLogger.log("Set", "Sticker path: " + path);
            }
        });
    }

    // --- Bindings ---
    title: "Sticker Settings"
    isSubPage: true

    // --- Live Preview Card ---
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Math.round(180 * Theming.paddingMultiplier)
        radius: Theming.radiusLg
        color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.layerTransparency)
        clip: true

        // Checkerboard / subtle background pattern hint
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Theming.withAlpha(Theming.surfaceContainer, 0.4)
        }

        // Centered sticker preview with live outline glow
        Item {
            anchors.centerIn: parent
            width: Math.round(120 * Theming.paddingMultiplier)
            height: width

            Image {
                id: previewImage

                anchors.fill: parent
                source: root.hasSticker ? (root.stickerPath.startsWith("/") ? "file://" + root.stickerPath : root.stickerPath) : ""
                fillMode: Image.PreserveAspectFit
                cache: false
                sourceSize: Qt.size(240, 240)
                visible: root.hasSticker

                layer.enabled: root.outlineWidth > 0
                layer.effect: MultiEffect {
                    shadowEnabled: root.outlineWidth > 0
                    shadowBlur: Math.min(1.0, root.outlineWidth / 24.0)
                    blurMax: 32
                    shadowColor: "#ffffff"
                    shadowOpacity: 1.0
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                }
            }

            // Placeholder illustration when no image is selected
            Column {
                anchors.centerIn: parent
                spacing: Theming.spacingSm
                visible: !root.hasSticker

                MatusIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.pixelSize: Math.round(44 * Theming.fontMultiplier)
                    text: "auto_awesome"
                    color: Theming.primary
                }

                MatusText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No image selected"
                    size: Theming.fontSizeSmall
                    color: Theming.surfaceVariantOn
                }
            }
        }

        // Quick browse button at top-right of preview card
        MatusButton {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Theming.spacingMd
            size: MatusButton.Size.S
            text: root.hasSticker ? "Change Image" : "Select Image"
            iconName: "folder_open"
            onClicked: root.browseForSticker()
        }
    }

    // --- Rows ---
    HubSectionHeader {
        first: false
        text: "Configuration"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "visibility"
        title: "Sticker on desktop"
        subtitle: "Display this sticker on your desktop wallpaper"
        active: MatusConfig.backgroundWidgets.sticker.enabled
        checked: MatusConfig.backgroundWidgets.sticker.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.sticker.enabled = !MatusConfig.backgroundWidgets.sticker.enabled;
            MatusLogger.log("Set", "Sticker enabled: " + MatusConfig.backgroundWidgets.sticker.enabled);
        }
    }

    MatusConnectedRow {
        first: false
        last: false
        interactive: false
        iconName: "photo"
        title: "Sticker image"
        subtitle: root.hasSticker ? root.stickerPath.split("/").pop() : "Browse for an image (PNG, SVG, WebP, GIF)"
        active: true

        rightChildren: [
            MatusResetButton {
                isModified: root.hasSticker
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
                onClicked: root.browseForSticker()
            }
        ]
    }

    MatusSliderRow {
        id: sizeSlider

        first: false
        last: false
        connected: true
        title: "Sticker size"
        subtitle: "Display dimensions of the sticker"
        iconName: "photo_size_select_large"
        sliderVariant: MatusSlider.Variant.XXS
        value: root.stickerSize
        minValue: 60
        maxValue: 400
        unit: " px"
        defaultValue: 200
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.sticker.size = newValue;
            MatusLogger.log("Set", "Sticker size: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.sticker.size = 200;
            sizeSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.sticker.size || 200;
            });
            MatusLogger.log("Set", "Sticker size reset to 200px");
        }
    }

    MatusSliderRow {
        id: outlineSlider

        first: false
        last: true
        connected: true
        title: "Outline glow width"
        subtitle: "White silhouette glow around sticker edges"
        iconName: "contrast"
        sliderVariant: MatusSlider.Variant.XXS
        value: root.outlineWidth
        minValue: 0
        maxValue: 24
        unit: " px"
        defaultValue: 8
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.sticker.outlineWidth = newValue;
            MatusLogger.log("Set", "Sticker outline: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.sticker.outlineWidth = 8;
            outlineSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.sticker.outlineWidth || 8;
            });
            MatusLogger.log("Set", "Sticker outline reset to 8px");
        }
    }
}

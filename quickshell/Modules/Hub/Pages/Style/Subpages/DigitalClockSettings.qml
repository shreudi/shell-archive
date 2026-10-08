pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

// Digital clock settings — enable toggle, the pixel/stacked style switch and their rows. Inline section of BackgroundWidgetsSettings (not a sub-page).
Column {
    id: root

    // --- Shared inputs (injected by the host page) ---
    required property var alignModel
    required property var keyIndex

    // --- Models ---

    readonly property var presetModel: [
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
        }
    ]

    readonly property var digitalStyleModel: [
        {
            "text": "Pixel",
            "value": "pixel"
        },
        {
            "text": "Stacked",
            "value": "stacked"
        }
    ]

    readonly property var orientationModel: [
        {
            "text": "Vertical",
            "value": "vertical"
        },
        {
            "text": "Horizontal",
            "value": "horizontal"
        }
    ]

    readonly property var hourFormatModel: [
        {
            "text": "24-hour",
            "value": false
        },
        {
            "text": "12-hour",
            "value": true
        }
    ]

    readonly property var pixelFontModel: [
        {
            "text": "Google Sans Flex",
            "value": "gsans"
        },
        {
            "text": "Titan One",
            "value": "titan"
        }
    ]

    readonly property var stackedWeightModel: [
        {
            "text": "Light",
            "value": "light"
        },
        {
            "text": "Regular",
            "value": "regular"
        },
        {
            "text": "Medium",
            "value": "medium"
        },
        {
            "text": "Bold",
            "value": "bold"
        }
    ]

    // --- Index helpers ---

    function presetIndex() {
        var s = MatusConfig.backgroundWidgets.clock.digital.preset || "material";
        for (let i = 0; i < presetModel.length; i++) {
            if (presetModel[i].value === s)
                return i;
        }
        return 1;
    }

    function digitalStyleIndex() {
        var s = MatusConfig.backgroundWidgets.clock.digital.style;
        for (let i = 0; i < digitalStyleModel.length; i++) {
            if (digitalStyleModel[i].value === s)
                return i;
        }
        return 0;
    }

    function orientationIndex() {
        var s = MatusConfig.backgroundWidgets.clock.digital.pixel.orientation;
        for (let i = 0; i < orientationModel.length; i++) {
            if (orientationModel[i].value === s)
                return i;
        }
        return 0;
    }

    function hourFormatIndex() {
        var s = MatusConfig.backgroundWidgets.clock.digital.pixel.hour12;
        for (let i = 0; i < hourFormatModel.length; i++) {
            if (hourFormatModel[i].value === s)
                return i;
        }
        return 0;
    }

    function pixelFontIndex() {
        var s = MatusConfig.backgroundWidgets.clock.digital.pixel.font;
        for (let i = 0; i < pixelFontModel.length; i++) {
            if (pixelFontModel[i].value === s)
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
        text: "Digital Clock"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.clock.digital.enabled
        iconName: "schedule"
        title: "Digital clock"
        subtitle: "Pixel digits or stacked date and time widget on the desktop"
        active: MatusConfig.backgroundWidgets.clock.digital.enabled
        checked: MatusConfig.backgroundWidgets.clock.digital.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.clock.digital.enabled = !MatusConfig.backgroundWidgets.clock.digital.enabled;
            MatusLogger.log("Set", "Digital clock enabled: " + MatusConfig.backgroundWidgets.clock.digital.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Preset"
        subtitle: "Ambient glass reflection, frosted blur or solid Material surface"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.presetModel
                currentIndex: root.presetIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.preset = root.presetModel[index].value;
                    MatusLogger.log("Set", "Digital clock preset: " + root.presetModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled
        first: false
        last: false
        interactive: false
        iconName: "style"
        title: "Style"
        subtitle: "Giant pixel digits or stacked date and time"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.digitalStyleModel
                currentIndex: root.digitalStyleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.style = root.digitalStyleModel[index].value;
                    MatusLogger.log("Set", "Digital clock style: " + root.digitalStyleModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "pixel"
        first: false
        last: false
        interactive: false
        iconName: "swap_vert"
        title: "Digit layout"
        subtitle: "Stacked 2x2 grid or single horizontal row"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.orientationModel
                currentIndex: root.orientationIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.pixel.orientation = root.orientationModel[index].value;
                    MatusLogger.log("Set", "Pixel clock orientation: " + root.orientationModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "pixel"
        first: false
        last: false
        interactive: false
        iconName: "schedule"
        title: "Hour format"
        subtitle: "24-hour or 12-hour clock digits"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.hourFormatModel
                currentIndex: root.hourFormatIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.pixel.hour12 = root.hourFormatModel[index].value;
                    MatusLogger.log("Set", "Pixel clock hour format: " + (root.hourFormatModel[index].value ? "12-hour" : "24-hour"));
                }
            }
        ]
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "pixel"
        iconName: "palette"
        title: "Soft color"
        subtitle: "Matugen role for the soft digits"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.digital.pixel.softColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.digital.pixel.softColor = value;
            MatusLogger.log("Set", "Pixel clock soft color: " + value);
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "pixel"
        iconName: "palette"
        title: "Bold color"
        subtitle: "Matugen role for the bold digits"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.digital.pixel.boldColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.digital.pixel.boldColor = value;
            MatusLogger.log("Set", "Pixel clock bold color: " + value);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "pixel"
        first: false
        last: MatusConfig.backgroundWidgets.clock.digital.style === "pixel"
        interactive: false
        iconName: "font_download"
        title: "Digit font"
        subtitle: "Ultra-black variable Flex or display Titan One"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.pixelFontModel
                currentIndex: root.pixelFontIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.pixel.font = root.pixelFontModel[index].value;
                    MatusLogger.log("Set", "Pixel clock font: " + root.pixelFontModel[index].value);
                }
            }
        ]
    }

    // --- Stacked Clock Section ---

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "stacked"
        first: false
        last: false
        interactive: false
        iconName: "schedule"
        title: "Hour format"
        subtitle: "24-hour time or 12-hour with meridian tag"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.hourFormatModel
                currentIndex: root.keyIndex(root.hourFormatModel, MatusConfig.backgroundWidgets.clock.digital.stacked.hour12)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.stacked.hour12 = root.hourFormatModel[index].value;
                    MatusLogger.log("Set", "Stacked clock hour format: " + (root.hourFormatModel[index].value ? "12-hour" : "24-hour"));
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "stacked"
        first: false
        last: false
        iconName: "calendar_today"
        title: "Date stack"
        subtitle: "Weekday and ordinal day above the time"
        active: MatusConfig.backgroundWidgets.clock.digital.stacked.showDate
        checked: MatusConfig.backgroundWidgets.clock.digital.stacked.showDate
        onToggled: {
            MatusConfig.backgroundWidgets.clock.digital.stacked.showDate = !MatusConfig.backgroundWidgets.clock.digital.stacked.showDate;
            MatusLogger.log("Set", "Stacked clock show date: " + MatusConfig.backgroundWidgets.clock.digital.stacked.showDate);
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "stacked"
        iconName: "palette"
        title: "Time color"
        subtitle: "Matugen role for the time line"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.digital.stacked.timeColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.digital.stacked.timeColor = value;
            MatusLogger.log("Set", "Stacked clock time color: " + value);
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "stacked"
        iconName: "palette"
        title: "Label color"
        subtitle: "Matugen role for date and meridian text"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.digital.stacked.labelColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.digital.stacked.labelColor = value;
            MatusLogger.log("Set", "Stacked clock label color: " + value);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "stacked"
        first: false
        last: false
        interactive: false
        iconName: "format_align_left"
        title: "Alignment"
        subtitle: "Horizontal alignment of the text stack"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.alignModel
                currentIndex: root.keyIndex(root.alignModel, MatusConfig.backgroundWidgets.clock.digital.stacked.alignment)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.stacked.alignment = root.alignModel[index].value;
                    MatusLogger.log("Set", "Stacked clock alignment: " + root.alignModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "stacked"
        first: false
        last: false
        interactive: false
        iconName: "text_fields"
        title: "Time weight"
        subtitle: "Variable axis weight of the time digits"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.stackedWeightModel
                currentIndex: root.keyIndex(root.stackedWeightModel, MatusConfig.backgroundWidgets.clock.digital.stacked.fontWeight)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.stacked.fontWeight = root.stackedWeightModel[index].value;
                    MatusLogger.log("Set", "Stacked clock time weight: " + root.stackedWeightModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "stacked"
        first: false
        last: false
        interactive: false
        iconName: "notes"
        title: "Label weight"
        subtitle: "Variable axis weight of date and meridian text"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.stackedWeightModel
                currentIndex: root.keyIndex(root.stackedWeightModel, MatusConfig.backgroundWidgets.clock.digital.stacked.labelFontWeight)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.stacked.labelFontWeight = root.stackedWeightModel[index].value;
                    MatusLogger.log("Set", "Stacked clock label weight: " + root.stackedWeightModel[index].value);
                }
            }
        ]
    }

    MatusSliderRow {
        id: timeSizeSlider

        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "stacked"
        first: false
        last: false
        connected: true
        title: "Time size"
        subtitle: "Pixel size of the time and day number"
        iconName: "format_size"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.backgroundWidgets.clock.digital.stacked.fontSize
        minValue: 40
        maxValue: 200
        unit: " px"
        defaultValue: 84
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.clock.digital.stacked.fontSize = newValue;
            MatusLogger.log("Set", "Stacked clock time size: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.clock.digital.stacked.fontSize = 84;
            timeSizeSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.clock.digital.stacked.fontSize;
            });
            MatusLogger.log("Set", "Stacked clock time size reset to 84px");
        }
    }

    MatusSliderRow {
        id: labelSizeSlider

        visible: MatusConfig.backgroundWidgets.clock.digital.enabled && MatusConfig.backgroundWidgets.clock.digital.style === "stacked"
        first: false
        last: MatusConfig.backgroundWidgets.clock.digital.style === "stacked"
        connected: true
        title: "Label size"
        subtitle: "Pixel size of the weekday and meridian text"
        iconName: "format_size"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.backgroundWidgets.clock.digital.stacked.labelFontSize
        minValue: 20
        maxValue: 100
        unit: " px"
        defaultValue: 42
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.clock.digital.stacked.labelFontSize = newValue;
            MatusLogger.log("Set", "Stacked clock label size: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.clock.digital.stacked.labelFontSize = 42;
            labelSizeSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.clock.digital.stacked.labelFontSize;
            });
            MatusLogger.log("Set", "Stacked clock label size reset to 42px");
        }
    }
}

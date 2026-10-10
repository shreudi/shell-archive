pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

// Clock settings — enable toggles and customization for Cookie, Pixel, and Stacked clocks.
HubPageBase {
    id: root

    // --- Models ---
    readonly property var alignModel: [
        {
            "text": "Left",
            "value": "left"
        },
        {
            "text": "Center",
            "value": "center"
        },
        {
            "text": "Right",
            "value": "right"
        }
    ]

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

    readonly property var shapeModel: [
        {
            "text": "3 Sides",
            "value": "Gem"
        },
        {
            "text": "4 Sides",
            "value": "Cookie4Sided"
        },
        {
            "text": "5 Sides",
            "value": "Pentagon"
        },
        {
            "text": "7 Sides",
            "value": "Cookie7Sided"
        },
        {
            "text": "9 Sides",
            "value": "Cookie9Sided"
        },
        {
            "text": "12 Sides",
            "value": "Cookie12Sided"
        },
        {
            "text": "Sunny",
            "value": "Sunny"
        },
        {
            "text": "Circle",
            "value": "Circle"
        }
    ]

    readonly property var dialModel: [
        {
            "text": "Full",
            "value": "full"
        },
        {
            "text": "Dots",
            "value": "dots"
        },
        {
            "text": "Numbers",
            "value": "numbers"
        },
        {
            "text": "None",
            "value": "none"
        }
    ]

    readonly property var hourHandModel: [
        {
            "text": "Fill",
            "value": "fill"
        },
        {
            "text": "Hollow",
            "value": "hollow"
        },
        {
            "text": "Classic",
            "value": "classic"
        },
        {
            "text": "Hide",
            "value": "hide"
        }
    ]

    readonly property var minuteHandModel: [
        {
            "text": "Medium",
            "value": "medium"
        },
        {
            "text": "Bold",
            "value": "bold"
        },
        {
            "text": "Thin",
            "value": "thin"
        },
        {
            "text": "Classic",
            "value": "classic"
        },
        {
            "text": "Hide",
            "value": "hide"
        }
    ]

    readonly property var secondHandModel: [
        {
            "text": "Dot",
            "value": "dot"
        },
        {
            "text": "Line",
            "value": "line"
        },
        {
            "text": "Classic",
            "value": "classic"
        },
        {
            "text": "Hide",
            "value": "hide"
        }
    ]

    readonly property var dateStyleModel: [
        {
            "text": "Bubble",
            "value": "bubble"
        },
        {
            "text": "Rect",
            "value": "rect"
        },
        {
            "text": "Border",
            "value": "border"
        },
        {
            "text": "Hide",
            "value": "hide"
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

    function keyIndex(model, key) {
        for (let i = 0; i < model.length; i++) {
            if (model[i].value === key)
                return i;
        }
        return 0;
    }

    function cookiePresetIndex() {
        var s = MatusConfig.backgroundWidgets.clock.cookie.style || "material";
        for (let i = 0; i < presetModel.length; i++) {
            if (presetModel[i].value === s)
                return i;
        }
        return 1;
    }

    function pixelPresetIndex() {
        var s = MatusConfig.backgroundWidgets.clock.pixel.preset || "material";
        for (let i = 0; i < presetModel.length; i++) {
            if (presetModel[i].value === s)
                return i;
        }
        return 1;
    }

    function stackedPresetIndex() {
        var s = MatusConfig.backgroundWidgets.clock.stacked.preset || "material";
        for (let i = 0; i < presetModel.length; i++) {
            if (presetModel[i].value === s)
                return i;
        }
        return 1;
    }

    function shapeIndex() {
        var s = MatusConfig.backgroundWidgets.clock.cookie.shape;
        for (let i = 0; i < shapeModel.length; i++) {
            if (shapeModel[i].value === s)
                return i;
        }
        return 0;
    }

    function dialIndex() {
        var s = MatusConfig.backgroundWidgets.clock.cookie.dialNumberStyle;
        for (let i = 0; i < dialModel.length; i++) {
            if (dialModel[i].value === s)
                return i;
        }
        return 0;
    }

    function hourHandIndex() {
        var s = MatusConfig.backgroundWidgets.clock.cookie.hourHandStyle;
        for (let i = 0; i < hourHandModel.length; i++) {
            if (hourHandModel[i].value === s)
                return i;
        }
        return 0;
    }

    function minuteHandIndex() {
        var s = MatusConfig.backgroundWidgets.clock.cookie.minuteHandStyle;
        for (let i = 0; i < minuteHandModel.length; i++) {
            if (minuteHandModel[i].value === s)
                return i;
        }
        return 0;
    }

    function secondHandIndex() {
        var s = MatusConfig.backgroundWidgets.clock.cookie.secondHandStyle;
        for (let i = 0; i < secondHandModel.length; i++) {
            if (secondHandModel[i].value === s)
                return i;
        }
        return 0;
    }

    function dateStyleIndex() {
        var s = MatusConfig.backgroundWidgets.clock.cookie.dateStyle;
        for (let i = 0; i < dateStyleModel.length; i++) {
            if (dateStyleModel[i].value === s)
                return i;
        }
        return 0;
    }

    function orientationIndex() {
        var s = MatusConfig.backgroundWidgets.clock.pixel.orientation;
        for (let i = 0; i < orientationModel.length; i++) {
            if (orientationModel[i].value === s)
                return i;
        }
        return 0;
    }

    function pixelHourFormatIndex() {
        var s = MatusConfig.backgroundWidgets.clock.pixel.hour12;
        for (let i = 0; i < hourFormatModel.length; i++) {
            if (hourFormatModel[i].value === s)
                return i;
        }
        return 0;
    }

    function pixelFontIndex() {
        var s = MatusConfig.backgroundWidgets.clock.pixel.font;
        for (let i = 0; i < pixelFontModel.length; i++) {
            if (pixelFontModel[i].value === s)
                return i;
        }
        return 0;
    }

    // --- Bindings ---
    title: "Clock Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "Clock"
    }

    // --- Cookie Clock ---

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.clock.cookie.enabled
        iconName: "schedule"
        title: "Cookie clock"
        subtitle: "M3 Expressive morphing cookie dial"
        active: MatusConfig.backgroundWidgets.clock.cookie.enabled
        checked: MatusConfig.backgroundWidgets.clock.cookie.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.clock.cookie.enabled = !MatusConfig.backgroundWidgets.clock.cookie.enabled;
            MatusLogger.log("Set", "Cookie clock enabled: " + MatusConfig.backgroundWidgets.clock.cookie.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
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
                currentIndex: root.cookiePresetIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.style = root.presetModel[index].value;
                    MatusLogger.log("Set", "Cookie clock preset: " + root.presetModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        interactive: false
        iconName: "shapes"
        title: "Cookie shape"
        subtitle: "M3 Expressive morphing cookie lobe count"
        active: true

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.shapeModel
                currentIndex: root.shapeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.shape = root.shapeModel[index].value;
                    MatusLogger.log("Set", "Clock shape: " + root.shapeModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        interactive: false
        iconName: "pin"
        title: "Dial markings"
        subtitle: "Minute and hour markers on the dial face"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.dialModel
                currentIndex: root.dialIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.dialNumberStyle = root.dialModel[index].value;
                    MatusLogger.log("Set", "Clock dial style: " + root.dialModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        interactive: false
        iconName: "crop_portrait"
        title: "Hour hand"
        subtitle: "Style of the hour hand"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.hourHandModel
                currentIndex: root.hourHandIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.hourHandStyle = root.hourHandModel[index].value;
                    MatusLogger.log("Set", "Clock hour hand: " + root.hourHandModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        interactive: false
        iconName: "straighten"
        title: "Minute hand"
        subtitle: "Thickness and style of the minute hand"
        active: true

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: root.minuteHandModel
                currentIndex: root.minuteHandIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.minuteHandStyle = root.minuteHandModel[index].value;
                    MatusLogger.log("Set", "Clock minute hand: " + root.minuteHandModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        interactive: false
        iconName: "timer"
        title: "Second hand"
        subtitle: "Style of the second hand indicator"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.secondHandModel
                currentIndex: root.secondHandIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.secondHandStyle = root.secondHandModel[index].value;
                    MatusLogger.log("Set", "Clock second hand: " + root.secondHandModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        interactive: false
        iconName: "calendar_today"
        title: "Date indicator"
        subtitle: "Display current date tag on the clock"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.dateStyleModel
                currentIndex: root.dateStyleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.dateStyle = root.dateStyleModel[index].value;
                    MatusLogger.log("Set", "Clock date style: " + root.dateStyleModel[index].value);
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        iconName: "pin"
        title: "Digital time indicators"
        subtitle: "Show digital hour and minute digits in center"
        active: MatusConfig.backgroundWidgets.clock.cookie.timeIndicators
        checked: MatusConfig.backgroundWidgets.clock.cookie.timeIndicators
        onToggled: {
            MatusConfig.backgroundWidgets.clock.cookie.timeIndicators = !MatusConfig.backgroundWidgets.clock.cookie.timeIndicators;
            MatusLogger.log("Set", "Clock time indicators: " + MatusConfig.backgroundWidgets.clock.cookie.timeIndicators);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: true
        iconName: "rotate_right"
        title: "Continuous rotation"
        subtitle: "Subtle continuous ambient rotation of the cookie background"
        active: MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate
        checked: MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate
        onToggled: {
            MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate = !MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate;
            MatusLogger.log("Set", "Clock constantly rotate: " + MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate);
        }
    }

    // --- Pixel Clock ---

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.clock.pixel.enabled
        iconName: "pin"
        title: "Pixel clock"
        subtitle: "Google Pixel-style large digit typography"
        active: MatusConfig.backgroundWidgets.clock.pixel.enabled
        checked: MatusConfig.backgroundWidgets.clock.pixel.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.clock.pixel.enabled = !MatusConfig.backgroundWidgets.clock.pixel.enabled;
            MatusLogger.log("Set", "Pixel clock enabled: " + MatusConfig.backgroundWidgets.clock.pixel.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.pixel.enabled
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
                currentIndex: root.pixelPresetIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.pixel.preset = root.presetModel[index].value;
                    MatusLogger.log("Set", "Pixel clock preset: " + root.presetModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.pixel.enabled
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
                    MatusConfig.backgroundWidgets.clock.pixel.orientation = root.orientationModel[index].value;
                    MatusLogger.log("Set", "Pixel clock orientation: " + root.orientationModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.pixel.enabled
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
                currentIndex: root.pixelHourFormatIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.pixel.hour12 = root.hourFormatModel[index].value;
                    MatusLogger.log("Set", "Pixel clock hour format: " + (root.hourFormatModel[index].value ? "12-hour" : "24-hour"));
                }
            }
        ]
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.pixel.enabled
        iconName: "palette"
        title: "Soft color"
        subtitle: "Matugen role for the soft digits"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.pixel.softColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.pixel.softColor = value;
            MatusLogger.log("Set", "Pixel clock soft color: " + value);
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.pixel.enabled
        iconName: "palette"
        title: "Bold color"
        subtitle: "Matugen role for the bold digits"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.pixel.boldColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.pixel.boldColor = value;
            MatusLogger.log("Set", "Pixel clock bold color: " + value);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.pixel.enabled
        first: false
        last: true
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
                    MatusConfig.backgroundWidgets.clock.pixel.font = root.pixelFontModel[index].value;
                    MatusLogger.log("Set", "Pixel clock font: " + root.pixelFontModel[index].value);
                }
            }
        ]
    }

    // --- Stacked Clock ---

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.clock.stacked.enabled
        iconName: "vertical_align_bottom"
        title: "Stacked clock"
        subtitle: "Stacked day and time text layout"
        active: MatusConfig.backgroundWidgets.clock.stacked.enabled
        checked: MatusConfig.backgroundWidgets.clock.stacked.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.clock.stacked.enabled = !MatusConfig.backgroundWidgets.clock.stacked.enabled;
            MatusLogger.log("Set", "Stacked clock enabled: " + MatusConfig.backgroundWidgets.clock.stacked.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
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
                currentIndex: root.stackedPresetIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.stacked.preset = root.presetModel[index].value;
                    MatusLogger.log("Set", "Stacked clock preset: " + root.presetModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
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
                currentIndex: root.keyIndex(root.hourFormatModel, MatusConfig.backgroundWidgets.clock.stacked.hour12)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.stacked.hour12 = root.hourFormatModel[index].value;
                    MatusLogger.log("Set", "Stacked clock hour format: " + (root.hourFormatModel[index].value ? "12-hour" : "24-hour"));
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        iconName: "calendar_today"
        title: "Date stack"
        subtitle: "Weekday and ordinal day above the time"
        active: MatusConfig.backgroundWidgets.clock.stacked.showDate
        checked: MatusConfig.backgroundWidgets.clock.stacked.showDate
        onToggled: {
            MatusConfig.backgroundWidgets.clock.stacked.showDate = !MatusConfig.backgroundWidgets.clock.stacked.showDate;
            MatusLogger.log("Set", "Stacked clock show date: " + MatusConfig.backgroundWidgets.clock.stacked.showDate);
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        iconName: "palette"
        title: "Time color"
        subtitle: "Matugen role for the time line"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.stacked.timeColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.stacked.timeColor = value;
            MatusLogger.log("Set", "Stacked clock time color: " + value);
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        iconName: "palette"
        title: "Label color"
        subtitle: "Matugen role for date and meridian text"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.stacked.labelColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.stacked.labelColor = value;
            MatusLogger.log("Set", "Stacked clock label color: " + value);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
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
                currentIndex: root.keyIndex(root.alignModel, MatusConfig.backgroundWidgets.clock.stacked.alignment)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.stacked.alignment = root.alignModel[index].value;
                    MatusLogger.log("Set", "Stacked clock alignment: " + root.alignModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        interactive: false
        iconName: "format_bold"
        title: "Time weight"
        subtitle: "Variable-font weight of the time digits"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.stackedWeightModel
                currentIndex: root.keyIndex(root.stackedWeightModel, MatusConfig.backgroundWidgets.clock.stacked.fontWeight)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.stacked.fontWeight = root.stackedWeightModel[index].value;
                    MatusLogger.log("Set", "Stacked clock time weight: " + root.stackedWeightModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        interactive: false
        iconName: "format_bold"
        title: "Label weight"
        subtitle: "Variable-font weight of the date and meridian text"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.stackedWeightModel
                currentIndex: root.keyIndex(root.stackedWeightModel, MatusConfig.backgroundWidgets.clock.stacked.labelFontWeight)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.stacked.labelFontWeight = root.stackedWeightModel[index].value;
                    MatusLogger.log("Set", "Stacked clock label weight: " + root.stackedWeightModel[index].value);
                }
            }
        ]
    }

    MatusSliderRow {
        id: timeSizeSlider

        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        connected: true
        title: "Time size"
        subtitle: "Pixel size of the time and day number"
        iconName: "format_size"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.backgroundWidgets.clock.stacked.fontSize
        minValue: 40
        maxValue: 200
        unit: " px"
        defaultValue: 84
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.clock.stacked.fontSize = newValue;
            MatusLogger.log("Set", "Stacked clock time size: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.clock.stacked.fontSize = 84;
            timeSizeSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.clock.stacked.fontSize;
            });
            MatusLogger.log("Set", "Stacked clock time size reset to 84px");
        }
    }

    MatusSliderRow {
        id: labelSizeSlider

        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: true
        connected: true
        title: "Label size"
        subtitle: "Pixel size of the weekday and meridian text"
        iconName: "format_size"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.backgroundWidgets.clock.stacked.labelFontSize
        minValue: 20
        maxValue: 100
        unit: " px"
        defaultValue: 42
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.clock.stacked.labelFontSize = newValue;
            MatusLogger.log("Set", "Stacked clock label size: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.clock.stacked.labelFontSize = 42;
            labelSizeSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.clock.stacked.labelFontSize;
            });
            MatusLogger.log("Set", "Stacked clock label size reset to 42px");
        }
    }
}

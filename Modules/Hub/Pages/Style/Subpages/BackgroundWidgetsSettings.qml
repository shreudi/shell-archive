pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Pipewire
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Models & Indexes ---

    // Build device model from PipeWire sinks. "auto" follows the default sink
    readonly property var deviceModel: {
        var auto = [
            {
                text: "Auto (default)",
                value: "auto"
            }
        ];
        var nodes = Pipewire.nodes.values.filter(function (n) {
            return n.audio !== null && n.isSink === true && !n.isStream;
        });
        for (let i = 0; i < nodes.length; i++) {
            auto.push({
                text: nodes[i].description || nodes[i].name,
                value: nodes[i].name
            });
        }
        return auto;
    }

    readonly property var styleModel: [
        {
            "text": "Pure Wave",
            "value": "wave"
        },
        {
            "text": "Wave Outlined",
            "value": "wave_outlined"
        },
        {
            "text": "Bars",
            "value": "bars"
        }
    ]

    readonly property var fpsModel: [
        {
            "text": "15 fps",
            "value": 15
        },
        {
            "text": "30 fps",
            "value": 30
        },
        {
            "text": "60 fps",
            "value": 60
        },
        {
            "text": "90 fps",
            "value": 90
        },
        {
            "text": "120 fps",
            "value": 120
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

    readonly property var clockStyleModel: [
        {
            "text": "Cookie",
            "value": "cookie"
        },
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

    readonly property var stackedAlignModel: [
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

    function keyIndex(model, key) {
        for (let i = 0; i < model.length; i++) {
            if (model[i].value === key)
                return i;
        }
        return 0;
    }

    function sourceIndex() {
        var src = MatusConfig.visualiser.source;
        for (let i = 0; i < deviceModel.length; i++) {
            if (deviceModel[i].value === src)
                return i;
        }
        return 0;
    }

    function styleIndex() {
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === MatusConfig.visualiser.style)
                return i;
        }
        return 0;
    }

    function fpsIndex() {
        for (let i = 0; i < fpsModel.length; i++) {
            if (fpsModel[i].value === MatusConfig.visualiser.fps)
                return i;
        }
        return 2;
    }

    function clockStyleIndex() {
        var s = MatusConfig.backgroundWidgets.clock.digital.style;
        for (let i = 0; i < clockStyleModel.length; i++) {
            if (clockStyleModel[i].value === s)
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

    function shapeIndex() {
        var s = MatusConfig.backgroundWidgets.clock.analog.cookie.shape;
        for (let i = 0; i < shapeModel.length; i++) {
            if (shapeModel[i].value === s)
                return i;
        }
        return 0;
    }

    function dialIndex() {
        var s = MatusConfig.backgroundWidgets.clock.analog.cookie.dialNumberStyle;
        for (let i = 0; i < dialModel.length; i++) {
            if (dialModel[i].value === s)
                return i;
        }
        return 0;
    }

    function hourHandIndex() {
        var s = MatusConfig.backgroundWidgets.clock.analog.cookie.hourHandStyle;
        for (let i = 0; i < hourHandModel.length; i++) {
            if (hourHandModel[i].value === s)
                return i;
        }
        return 0;
    }

    function minuteHandIndex() {
        var s = MatusConfig.backgroundWidgets.clock.analog.cookie.minuteHandStyle;
        for (let i = 0; i < minuteHandModel.length; i++) {
            if (minuteHandModel[i].value === s)
                return i;
        }
        return 0;
    }

    function secondHandIndex() {
        var s = MatusConfig.backgroundWidgets.clock.analog.cookie.secondHandStyle;
        for (let i = 0; i < secondHandModel.length; i++) {
            if (secondHandModel[i].value === s)
                return i;
        }
        return 0;
    }

    function dateStyleIndex() {
        var s = MatusConfig.backgroundWidgets.clock.analog.cookie.dateStyle;
        for (let i = 0; i < dateStyleModel.length; i++) {
            if (dateStyleModel[i].value === s)
                return i;
        }
        return 0;
    }

    title: "Background Widget Settings"
    isSubPage: true

    // --- Clock Section ---
    HubSectionHeader {
        first: true
        text: "Analog Clock"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.clock.analog.enabled
        iconName: "schedule"
        title: "Analog clock"
        subtitle: "Cookie dial widget on the desktop"
        active: MatusConfig.backgroundWidgets.clock.analog.enabled
        checked: MatusConfig.backgroundWidgets.clock.analog.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.clock.analog.enabled = !MatusConfig.backgroundWidgets.clock.analog.enabled;
            MatusLogger.log("Set", "Analog clock enabled: " + MatusConfig.backgroundWidgets.clock.analog.enabled);
        }
    }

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
        title: "Style"
        subtitle: "Giant pixel digits or stacked date and time"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.clockStyleModel
                currentIndex: root.clockStyleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.style = root.clockStyleModel[index].value;
                    MatusLogger.log("Set", "Digital clock style: " + root.clockStyleModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.analog.enabled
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
                    MatusConfig.backgroundWidgets.clock.analog.cookie.shape = root.shapeModel[index].value;
                    MatusLogger.log("Set", "Clock shape: " + root.shapeModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.analog.enabled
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
                    MatusConfig.backgroundWidgets.clock.analog.cookie.dialNumberStyle = root.dialModel[index].value;
                    MatusLogger.log("Set", "Clock dial style: " + root.dialModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.analog.enabled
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
                    MatusConfig.backgroundWidgets.clock.analog.cookie.hourHandStyle = root.hourHandModel[index].value;
                    MatusLogger.log("Set", "Clock hour hand: " + root.hourHandModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.analog.enabled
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
                    MatusConfig.backgroundWidgets.clock.analog.cookie.minuteHandStyle = root.minuteHandModel[index].value;
                    MatusLogger.log("Set", "Clock minute hand: " + root.minuteHandModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.analog.enabled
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
                    MatusConfig.backgroundWidgets.clock.analog.cookie.secondHandStyle = root.secondHandModel[index].value;
                    MatusLogger.log("Set", "Clock second hand: " + root.secondHandModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.analog.enabled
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
                    MatusConfig.backgroundWidgets.clock.analog.cookie.dateStyle = root.dateStyleModel[index].value;
                    MatusLogger.log("Set", "Clock date style: " + root.dateStyleModel[index].value);
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.analog.enabled
        first: false
        last: false
        iconName: "pin"
        title: "Digital time indicators"
        subtitle: "Show digital hour and minute digits in center"
        active: MatusConfig.backgroundWidgets.clock.analog.cookie.timeIndicators
        checked: MatusConfig.backgroundWidgets.clock.analog.cookie.timeIndicators
        onToggled: {
            MatusConfig.backgroundWidgets.clock.analog.cookie.timeIndicators = !MatusConfig.backgroundWidgets.clock.analog.cookie.timeIndicators;
            MatusLogger.log("Set", "Clock time indicators: " + MatusConfig.backgroundWidgets.clock.analog.cookie.timeIndicators);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.analog.enabled
        first: false
        last: true
        iconName: "rotate_right"
        title: "Continuous rotation"
        subtitle: "Subtle continuous ambient rotation of the cookie background"
        active: MatusConfig.backgroundWidgets.clock.analog.cookie.constantlyRotate
        checked: MatusConfig.backgroundWidgets.clock.analog.cookie.constantlyRotate
        onToggled: {
            MatusConfig.backgroundWidgets.clock.analog.cookie.constantlyRotate = !MatusConfig.backgroundWidgets.clock.analog.cookie.constantlyRotate;
            MatusLogger.log("Set", "Clock constantly rotate: " + MatusConfig.backgroundWidgets.clock.analog.cookie.constantlyRotate);
        }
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
                model: root.stackedAlignModel
                currentIndex: root.keyIndex(root.stackedAlignModel, MatusConfig.backgroundWidgets.clock.digital.stacked.alignment)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.digital.stacked.alignment = root.stackedAlignModel[index].value;
                    MatusLogger.log("Set", "Stacked clock alignment: " + root.stackedAlignModel[index].value);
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

    // --- At a Glance Section ---
    HubSectionHeader {
        first: false
        text: "At a Glance"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.atAGlance.enabled
        iconName: "widgets"
        title: "At a glance"
        subtitle: "Greeting, date and rotating quote on the desktop"
        active: MatusConfig.backgroundWidgets.atAGlance.enabled
        checked: MatusConfig.backgroundWidgets.atAGlance.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.enabled = !MatusConfig.backgroundWidgets.atAGlance.enabled;
            MatusLogger.log("Set", "At a glance enabled: " + MatusConfig.backgroundWidgets.atAGlance.enabled);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "waving_hand"
        title: "Greeting line"
        subtitle: "Time-of-day greeting above the date"
        active: MatusConfig.backgroundWidgets.atAGlance.showGreeting
        checked: MatusConfig.backgroundWidgets.atAGlance.showGreeting
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.showGreeting = !MatusConfig.backgroundWidgets.atAGlance.showGreeting;
            MatusLogger.log("Set", "At a glance greeting: " + MatusConfig.backgroundWidgets.atAGlance.showGreeting);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "calendar_today"
        title: "Date line"
        subtitle: "Full weekday and month-day date"
        active: MatusConfig.backgroundWidgets.atAGlance.showDate
        checked: MatusConfig.backgroundWidgets.atAGlance.showDate
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.showDate = !MatusConfig.backgroundWidgets.atAGlance.showDate;
            MatusLogger.log("Set", "At a glance date: " + MatusConfig.backgroundWidgets.atAGlance.showDate);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "format_quote"
        title: "Rotating content"
        subtitle: "Bluetooth battery or a time-of-day quote, shown when weather isn't"
        active: MatusConfig.backgroundWidgets.atAGlance.showQuote
        checked: MatusConfig.backgroundWidgets.atAGlance.showQuote
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.showQuote = !MatusConfig.backgroundWidgets.atAGlance.showQuote;
            MatusLogger.log("Set", "At a glance quote: " + MatusConfig.backgroundWidgets.atAGlance.showQuote);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "partly_cloudy_day"
        title: "Weather line"
        subtitle: "Temperature and conditions, Pixel-style ambient line"
        active: MatusConfig.backgroundWidgets.atAGlance.showWeather
        checked: MatusConfig.backgroundWidgets.atAGlance.showWeather
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.showWeather = !MatusConfig.backgroundWidgets.atAGlance.showWeather;
            MatusLogger.log("Set", "At a glance weather: " + MatusConfig.backgroundWidgets.atAGlance.showWeather);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        iconName: "music_note"
        title: "Now Playing"
        subtitle: "Swap to song title and artist while media plays"
        active: MatusConfig.backgroundWidgets.atAGlance.showMedia
        checked: MatusConfig.backgroundWidgets.atAGlance.showMedia
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.showMedia = !MatusConfig.backgroundWidgets.atAGlance.showMedia;
            MatusLogger.log("Set", "At a glance now playing: " + MatusConfig.backgroundWidgets.atAGlance.showMedia);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        interactive: false
        iconName: "format_align_left"
        title: "Alignment"
        subtitle: "Horizontal alignment of the text stack"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.stackedAlignModel
                currentIndex: root.keyIndex(root.stackedAlignModel, MatusConfig.backgroundWidgets.atAGlance.alignment)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.atAGlance.alignment = root.stackedAlignModel[index].value;
                    MatusLogger.log("Set", "At a glance alignment: " + root.stackedAlignModel[index].value);
                }
            }
        ]
    }

    MatusSliderRow {
        id: atAGlanceSizeSlider

        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: false
        connected: true
        title: "Base size"
        subtitle: "Pixel size of the date line; greeting and content scale off it"
        iconName: "format_size"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.backgroundWidgets.atAGlance.fontSize
        minValue: 12
        maxValue: 60
        unit: " px"
        defaultValue: 24
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.atAGlance.fontSize = newValue;
            MatusLogger.log("Set", "At a glance font size: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.atAGlance.fontSize = 24;
            atAGlanceSizeSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.atAGlance.fontSize;
            });
            MatusLogger.log("Set", "At a glance font size reset to 24px");
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        iconName: "palette"
        title: "Greeting color"
        subtitle: "Matugen role for the greeting line"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.atAGlance.greetingColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.atAGlance.greetingColor = value;
            MatusLogger.log("Set", "At a glance greeting color: " + value);
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        iconName: "palette"
        title: "Date color"
        subtitle: "Matugen role for the date line"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.atAGlance.dateColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.atAGlance.dateColor = value;
            MatusLogger.log("Set", "At a glance date color: " + value);
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        iconName: "palette"
        title: "Content color"
        subtitle: "Matugen role for the quote and battery line"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.atAGlance.contentColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.atAGlance.contentColor = value;
            MatusLogger.log("Set", "At a glance content color: " + value);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.atAGlance.enabled
        first: false
        last: true
        iconName: "open_in_full"
        title: "Reset width"
        subtitle: "Return to hugging content width (drag the corner handle to resize)"
        active: MatusConfig.backgroundWidgets.atAGlance.customWidth > 0
        checked: false
        onToggled: {
            MatusConfig.backgroundWidgets.atAGlance.customWidth = 0;
            MatusLogger.log("Set", "At a glance width reset to content");
        }
    }

    // --- Audio Visualiser Section ---
    HubSectionHeader {
        first: false
        text: "Audio Visualiser"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.visualiser.enabled
        iconName: "graphic_eq"
        title: "Audio visualiser"
        subtitle: !enabled ? "Unavailable while Game Mode disables CAVA" : "Mountain-wave behind the desktop"
        enabled: !MatusGamemodeService.isLocked("cava")
        active: MatusConfig.visualiser.enabled
        checked: MatusConfig.visualiser.enabled
        onToggled: {
            MatusConfig.visualiser.enabled = !MatusConfig.visualiser.enabled;
            MatusLogger.log("Set", "Visualiser enabled: " + MatusConfig.visualiser.enabled);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.visualiser.enabled
        first: false
        last: false
        iconName: "layers_clear"
        title: "Auto-hide dock"
        subtitle: "Hide the dock while the visualiser is active"
        active: MatusConfig.visualiser.autoHideDock
        checked: MatusConfig.visualiser.autoHideDock
        onToggled: {
            MatusConfig.visualiser.autoHideDock = !MatusConfig.visualiser.autoHideDock;
            MatusLogger.log("Set", "Visualiser auto-hide dock: " + MatusConfig.visualiser.autoHideDock);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualiser.enabled
        first: false
        last: false
        interactive: false
        iconName: "cadence"
        title: "Style"
        subtitle: "Smooth wave or discrete frequency bars"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.styleModel
                currentIndex: root.styleIndex()
                onSelected: function (index) {
                    MatusConfig.visualiser.style = root.styleModel[index].value;
                    MatusLogger.log("Set", "Visualiser style: " + root.styleModel[index].value);
                }
            }
        ]
    }

    MatusStepperRow {
        visible: MatusConfig.visualiser.enabled && MatusConfig.visualiser.style === "bars"
        first: false
        last: false
        title: "Corner rounding"
        subtitle: "Rounding of bar top corners"
        iconName: "rounded_corner"
        suffix: "px"
        value: MatusConfig.visualiser.rounding
        from: 0
        to: 24
        stepSize: 1
        onValueModified: function (newValue) {
            var val = Math.max(0, Math.min(24, Math.round(newValue)));
            MatusConfig.visualiser.rounding = val;
            MatusLogger.log("Set", "Visualiser rounding: " + val + "px");
        }
    }

    MatusStepperRow {
        visible: MatusConfig.visualiser.enabled && MatusConfig.visualiser.style === "bars"
        first: false
        last: false
        title: "Bar spacing"
        subtitle: "Gap between individual frequency bars"
        iconName: "space_bar"
        suffix: "px"
        value: MatusConfig.visualiser.spacing
        from: 0
        to: 20
        stepSize: 1
        onValueModified: function (newValue) {
            var val = Math.max(0, Math.min(20, Math.round(newValue)));
            MatusConfig.visualiser.spacing = val;
            MatusLogger.log("Set", "Visualiser spacing: " + val + "px");
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.visualiser.enabled
        iconName: "palette"
        title: "Color palette"
        subtitle: "Theme color palette for the visualiser"
        model: Theming.pairRoles
        currentKey: MatusConfig.visualiser.color
        onPicked: function (value) {
            MatusConfig.visualiser.color = value;
            MatusLogger.log("Set", "Visualiser color: " + value);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualiser.enabled
        first: false
        last: false
        interactive: false
        iconName: "speed"
        title: "Frame rate"
        subtitle: "Higher is smoother and costs more CPU"
        active: true

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.fpsModel
                currentIndex: root.fpsIndex()
                onSelected: function (index) {
                    MatusConfig.visualiser.fps = root.fpsModel[index].value;
                    MatusLogger.log("Set", "Visualiser fps: " + root.fpsModel[index].value);
                }
            }
        ]
    }

    MatusStepperRow {
        visible: MatusConfig.visualiser.enabled
        first: false
        last: false
        title: "Frequency bars"
        subtitle: "Number of FFT bars sent by cava"
        iconName: "bar_chart"
        value: MatusConfig.visualiser.bars
        from: 20
        to: 120
        stepSize: 10
        onValueModified: function (newValue) {
            var val = Math.max(20, Math.min(120, Math.round(newValue / 10) * 10));
            MatusConfig.visualiser.bars = val;
            MatusLogger.log("Set", "Visualiser bars: " + val);
        }
    }

    MatusStepperRow {
        visible: MatusConfig.visualiser.enabled
        first: false
        last: false
        title: "Gain"
        subtitle: "Amplitude gain of the visualiser"
        iconName: "bar_chart"
        value: MatusConfig.visualiser.gain
        from: 0.0
        to: 2.0
        stepSize: 0.10
        onValueModified: function (newValue) {
            MatusConfig.visualiser.gain = Math.max(0.0, Math.min(2.0, newValue));
            MatusLogger.log("Set", "Visualiser gain: " + newValue);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualiser.enabled
        first: false
        last: true
        interactive: false
        iconName: "speaker"
        title: "Input device"
        subtitle: "Audio source for the visualiser"
        active: true

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.deviceModel
                currentIndex: root.sourceIndex()
                onSelected: function (index) {
                    MatusConfig.visualiser.source = root.deviceModel[index].value;
                    MatusLogger.log("Set", "Visualiser source: " + root.deviceModel[index].value);
                }
            }
        ]
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Analog clock settings — enable toggle and the cookie dial rows. Inline section of BackgroundWidgetsSettings (not a sub-page).
Column {
    id: root

    // --- Models ---

    readonly property var styleModel: [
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

    // --- Index helpers ---

    function styleIndex() {
        var s = MatusConfig.backgroundWidgets.clock.analog.style || "material";
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === s)
                return i;
        }
        return 1;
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

    // --- Bindings ---

    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    // --- Rows ---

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

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.analog.enabled
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Preset"
        subtitle: "Ambient glass reflection, frosted blur or solid Material surface"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.styleModel
                currentIndex: root.styleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.analog.style = root.styleModel[index].value;
                    MatusLogger.log("Set", "Clock preset: " + root.styleModel[index].value);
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
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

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
            "text": "Circle",
            "value": "Circle"
        },
        {
            "text": "Square",
            "value": "Square"
        },
        {
            "text": "Flower",
            "value": "Sunny"
        },
        {
            "text": "Clover",
            "value": "Clover4Leaf"
        },
        {
            "text": "Heart",
            "value": "Heart"
        },
        {
            "text": "Pill",
            "value": "Pill"
        }
    ]

    readonly property var dialModel: [
        {
            "text": "Full",
            "value": "full"
        },
        {
            "text": "Cardinal",
            "value": "cardinal"
        },
        {
            "text": "Minimal",
            "value": "minimal"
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
    function cookiePresetIndex() {
        var s = MatusConfig.backgroundWidgets.clock.cookie.style || "material";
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

    // --- Bindings ---
    title: "Cookie Clock Settings"
    isSubPage: true

    // --- Rows ---
    HubSectionHeader {
        first: true
        text: "Cookie Clock"
    }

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
            MatusConnectedButton {
                model: root.shapeModel
                currentIndex: root.shapeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.shape = root.shapeModel[index].value;
                    MatusLogger.log("Set", "Cookie clock shape: " + root.shapeModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        interactive: false
        iconName: "dialpad"
        title: "Dial style"
        subtitle: "Numeral markers or clean dial silhouette"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.dialModel
                currentIndex: root.dialIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.dialNumberStyle = root.dialModel[index].value;
                    MatusLogger.log("Set", "Cookie clock dial style: " + root.dialModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        interactive: false
        iconName: "schedule"
        title: "Hour hand"
        subtitle: "Width and visual weight of the hour hand"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.hourHandModel
                currentIndex: root.hourHandIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.hourHandStyle = root.hourHandModel[index].value;
                    MatusLogger.log("Set", "Cookie clock hour hand: " + root.hourHandModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        interactive: false
        iconName: "schedule"
        title: "Minute hand"
        subtitle: "Width and visual weight of the minute hand"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.minuteHandModel
                currentIndex: root.minuteHandIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.minuteHandStyle = root.minuteHandModel[index].value;
                    MatusLogger.log("Set", "Cookie clock minute hand: " + root.minuteHandModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        interactive: false
        iconName: "schedule"
        title: "Second hand"
        subtitle: "Continuous sweep, stepping or hidden second hand"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.secondHandModel
                currentIndex: root.secondHandIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.secondHandStyle = root.secondHandModel[index].value;
                    MatusLogger.log("Set", "Cookie clock second hand: " + root.secondHandModel[index].value);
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
        title: "Date style"
        subtitle: "Date chip format and container shape"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.dateStyleModel
                currentIndex: root.dateStyleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.dateStyle = root.dateStyleModel[index].value;
                    MatusLogger.log("Set", "Cookie clock date style: " + root.dateStyleModel[index].value);
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        iconName: "more_horiz"
        title: "Time indicators"
        subtitle: "Hour tick markers around the dial perimeter"
        active: MatusConfig.backgroundWidgets.clock.cookie.timeIndicators
        checked: MatusConfig.backgroundWidgets.clock.cookie.timeIndicators
        onToggled: {
            MatusConfig.backgroundWidgets.clock.cookie.timeIndicators = !MatusConfig.backgroundWidgets.clock.cookie.timeIndicators;
            MatusLogger.log("Set", "Cookie clock time indicators: " + MatusConfig.backgroundWidgets.clock.cookie.timeIndicators);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: true
        iconName: "rotate_right"
        title: "Rotate shape"
        subtitle: "Slow continuous rotation of the outer cookie lobe shape"
        active: MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate
        checked: MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate
        onToggled: {
            MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate = !MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate;
            MatusLogger.log("Set", "Cookie clock rotate: " + MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate);
        }
    }
}

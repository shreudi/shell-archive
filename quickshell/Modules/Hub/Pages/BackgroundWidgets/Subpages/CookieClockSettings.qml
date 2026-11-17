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
    function keyIndex(model, val, defaultIdx = 0) {
        for (let i = 0; i < model.length; i++) {
            if (model[i].value === val)
                return i
        }
        return defaultIdx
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
            MatusConfig.backgroundWidgets.clock.cookie.enabled = !MatusConfig.backgroundWidgets.clock.cookie.enabled
            MatusLogger.log("Set", "Cookie clock enabled: " + MatusConfig.backgroundWidgets.clock.cookie.enabled)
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
                currentIndex: root.keyIndex(root.presetModel, MatusConfig.backgroundWidgets.clock.cookie.style || "material", 1)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.style = root.presetModel[index].value
                    MatusLogger.log("Set", "Cookie clock preset: " + root.presetModel[index].value)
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
                currentIndex: root.keyIndex(root.dialModel, MatusConfig.backgroundWidgets.clock.cookie.dialNumberStyle)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.dialNumberStyle = root.dialModel[index].value
                    MatusLogger.log("Set", "Cookie clock dial style: " + root.dialModel[index].value)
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
                currentIndex: root.keyIndex(root.hourHandModel, MatusConfig.backgroundWidgets.clock.cookie.hourHandStyle)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.hourHandStyle = root.hourHandModel[index].value
                    MatusLogger.log("Set", "Cookie clock hour hand: " + root.hourHandModel[index].value)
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
                currentIndex: root.keyIndex(root.minuteHandModel, MatusConfig.backgroundWidgets.clock.cookie.minuteHandStyle)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.minuteHandStyle = root.minuteHandModel[index].value
                    MatusLogger.log("Set", "Cookie clock minute hand: " + root.minuteHandModel[index].value)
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
                currentIndex: root.keyIndex(root.secondHandModel, MatusConfig.backgroundWidgets.clock.cookie.secondHandStyle)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.secondHandStyle = root.secondHandModel[index].value
                    MatusLogger.log("Set", "Cookie clock second hand: " + root.secondHandModel[index].value)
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
                currentIndex: root.keyIndex(root.dateStyleModel, MatusConfig.backgroundWidgets.clock.cookie.dateStyle)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.dateStyle = root.dateStyleModel[index].value
                    MatusLogger.log("Set", "Cookie clock date style: " + root.dateStyleModel[index].value)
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
                currentIndex: root.keyIndex(root.shapeModel, MatusConfig.backgroundWidgets.clock.cookie.shape)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.cookie.shape = root.shapeModel[index].value
                    MatusLogger.log("Set", "Cookie clock shape: " + root.shapeModel[index].value)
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
        subtitle: "Digital time readout inside the clock dial"
        active: MatusConfig.backgroundWidgets.clock.cookie.timeIndicators
        checked: MatusConfig.backgroundWidgets.clock.cookie.timeIndicators
        onToggled: {
            MatusConfig.backgroundWidgets.clock.cookie.timeIndicators = !MatusConfig.backgroundWidgets.clock.cookie.timeIndicators
            MatusLogger.log("Set", "Cookie clock time indicators: " + MatusConfig.backgroundWidgets.clock.cookie.timeIndicators)
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: false
        iconName: "rotate_right"
        title: "Rotate shape"
        subtitle: "Slow continuous rotation of the outer cookie lobe shape"
        active: MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate
        checked: MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate
        onToggled: {
            MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate = !MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate
            MatusLogger.log("Set", "Cookie clock rotate: " + MatusConfig.backgroundWidgets.clock.cookie.constantlyRotate)
        }
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.clock.cookie.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.clock.cookie.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.clock.cookie.scale = newValue / 100
            MatusLogger.log("Set", "Cookie clock scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.clock.cookie.scale = 1.0
            MatusLogger.log("Set", "Cookie clock scale reset to 100%")
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Todo settings — enable toggle, preset style, and card size selector.
HubPageBase {
    id: root

    // --- Models ---

    readonly property var sizeModel: [
        {
            "text": "1×1",
            "value": "1x1"
        },
        {
            "text": "1×2",
            "value": "1x2"
        },
        {
            "text": "2×2",
            "value": "2x2"
        },
        {
            "text": "2×3",
            "value": "2x3"
        }
    ]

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

    // --- Index helpers ---

    function sizeIndex() {
        var s = MatusConfig.backgroundWidgets.todo.sizeMode || "2x2"
        for (let i = 0; i < sizeModel.length; i++) {
            if (sizeModel[i].value === s)
                return i
        }
        return 2
    }

    function styleIndex() {
        var s = MatusConfig.backgroundWidgets.todo.style || "material"
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "Todo Checklist Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "To-Do Checklist"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.todo.enabled
        iconName: "checklist"
        title: "To-do list"
        subtitle: "Checklist widget backed by the shared task store"
        active: MatusConfig.backgroundWidgets.todo.enabled
        checked: MatusConfig.backgroundWidgets.todo.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.todo.enabled = !MatusConfig.backgroundWidgets.todo.enabled
            MatusLogger.log("Set", "Todo enabled: " + MatusConfig.backgroundWidgets.todo.enabled)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.todo.enabled
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Preset"
        subtitle: "Ambient glass, solid Material, or liquid frosted blur"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.styleModel
                currentIndex: root.styleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.todo.style = root.styleModel[index].value
                    MatusLogger.log("Set", "Todo preset: " + root.styleModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.todo.enabled
        first: false
        last: false
        interactive: false
        iconName: "dashboard"
        title: "Card size"
        subtitle: "Tile, strip, deck, or studio layout"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.sizeModel
                currentIndex: root.sizeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.todo.sizeMode = root.sizeModel[index].value
                    MatusLogger.log("Set", "Todo size: " + root.sizeModel[index].value)
                }
            }
        ]
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.todo.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.todo.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.todo.scale = newValue / 100
            MatusLogger.log("Set", "Todo scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.todo.scale = 1.0
            MatusLogger.log("Set", "Todo scale reset to 100%")
        }
    }
}

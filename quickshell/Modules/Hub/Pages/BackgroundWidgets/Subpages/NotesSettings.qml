pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Notes settings — enable toggle, preset style, and card size selector.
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
        var s = MatusConfig.backgroundWidgets.notes.sizeMode || "2x2"
        for (let i = 0; i < sizeModel.length; i++) {
            if (sizeModel[i].value === s)
                return i
        }
        return 2
    }

    function styleIndex() {
        var s = MatusConfig.backgroundWidgets.notes.style || "material"
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "Sticky Notes Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "Sticky Notes"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.notes.enabled
        iconName: "sticky_note_2"
        title: "Sticky notes"
        subtitle: "Notes widget backed by the shared notes store"
        active: MatusConfig.backgroundWidgets.notes.enabled
        checked: MatusConfig.backgroundWidgets.notes.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.notes.enabled = !MatusConfig.backgroundWidgets.notes.enabled
            MatusLogger.log("Set", "Notes enabled: " + MatusConfig.backgroundWidgets.notes.enabled)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.notes.enabled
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
                    MatusConfig.backgroundWidgets.notes.style = root.styleModel[index].value
                    MatusLogger.log("Set", "Notes preset: " + root.styleModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.notes.enabled
        first: false
        last: false
        interactive: false
        iconName: "dashboard"
        title: "Card size"
        subtitle: "Tile, strip, or deck layout"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.sizeModel
                currentIndex: root.sizeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.notes.sizeMode = root.sizeModel[index].value
                    MatusLogger.log("Set", "Notes size: " + root.sizeModel[index].value)
                }
            }
        ]
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.notes.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.notes.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.notes.scale = newValue / 100
            MatusLogger.log("Set", "Notes scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.notes.scale = 1.0
            MatusLogger.log("Set", "Notes scale reset to 100%")
        }
    }
}

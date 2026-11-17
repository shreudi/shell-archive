pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Calendar settings — enable toggle and card size selector.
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
        var s = MatusConfig.backgroundWidgets.calendar.sizeMode
        for (let i = 0; i < sizeModel.length; i++) {
            if (sizeModel[i].value === s)
                return i
        }
        return 2
    }

    function styleIndex() {
        var s = MatusConfig.backgroundWidgets.calendar.style || "material"
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "Calendar Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "Calendar"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.calendar.enabled
        iconName: "calendar_month"
        title: "Calendar"
        subtitle: "Month grid widget on the desktop"
        active: MatusConfig.backgroundWidgets.calendar.enabled
        checked: MatusConfig.backgroundWidgets.calendar.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.calendar.enabled = !MatusConfig.backgroundWidgets.calendar.enabled
            MatusLogger.log("Set", "Calendar enabled: " + MatusConfig.backgroundWidgets.calendar.enabled)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.calendar.enabled
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Preset"
        subtitle: "Ambient glass reflection or solid Material surface"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.styleModel
                currentIndex: root.styleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.calendar.style = root.styleModel[index].value
                    MatusLogger.log("Set", "Calendar preset: " + root.styleModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.calendar.enabled
        first: false
        last: false
        interactive: false
        iconName: "dashboard"
        title: "Card size"
        subtitle: "Tile, strip, grid, or hero layout"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.sizeModel
                currentIndex: root.sizeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.calendar.sizeMode = root.sizeModel[index].value
                    MatusLogger.log("Set", "Calendar size: " + root.sizeModel[index].value)
                }
            }
        ]
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.calendar.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.calendar.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.calendar.scale = newValue / 100
            MatusLogger.log("Set", "Calendar scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.calendar.scale = 1.0
            MatusLogger.log("Set", "Calendar scale reset to 100%")
        }
    }
}

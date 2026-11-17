pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// User profile card settings — enable toggle and card size selector.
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
        var s = MatusConfig.backgroundWidgets.usercard.sizeMode
        for (let i = 0; i < sizeModel.length; i++) {
            if (sizeModel[i].value === s)
                return i
        }
        return 2
    }

    function styleIndex() {
        var s = MatusConfig.backgroundWidgets.usercard.style || "material"
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "User Card Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "User Card"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.usercard.enabled
        iconName: "account_circle"
        title: "User card"
        subtitle: "Avatar, greeting and session shortcuts"
        active: MatusConfig.backgroundWidgets.usercard.enabled
        checked: MatusConfig.backgroundWidgets.usercard.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.usercard.enabled = !MatusConfig.backgroundWidgets.usercard.enabled
            MatusLogger.log("Set", "Usercard enabled: " + MatusConfig.backgroundWidgets.usercard.enabled)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.usercard.enabled
        first: false
        last: false
        interactive: false
        iconName: "dashboard"
        title: "Card size"
        subtitle: "Avatar tile, greeting, profile or stats layout"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.sizeModel
                currentIndex: root.sizeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.usercard.sizeMode = root.sizeModel[index].value
                    MatusLogger.log("Set", "Usercard size: " + root.sizeModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.usercard.enabled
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
                    MatusConfig.backgroundWidgets.usercard.style = root.styleModel[index].value
                    MatusLogger.log("Set", "Usercard preset: " + root.styleModel[index].value)
                }
            }
        ]
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.usercard.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.usercard.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.usercard.scale = newValue / 100
            MatusLogger.log("Set", "Usercard scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.usercard.scale = 1.0
            MatusLogger.log("Set", "Usercard scale reset to 100%")
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Media player settings — enable toggle and card size selector.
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
            "text": "1×3",
            "value": "1x3"
        },
        {
            "text": "2×3",
            "value": "2x3"
        }
    ]

    readonly property var backgroundModel: [
        {
            "text": "Album Art",
            "icon": "image",
            "value": "art"
        },
        {
            "text": "Wallpaper",
            "icon": "wallpaper",
            "value": "wallpaper"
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

    readonly property bool isGlass: (MatusConfig.backgroundWidgets.media.style || "material") === "glass"

    // --- Index helpers ---

    function sizeIndex() {
        var s = MatusConfig.backgroundWidgets.media.sizeMode
        for (let i = 0; i < sizeModel.length; i++) {
            if (sizeModel[i].value === s)
                return i
        }
        return 3
    }

    function styleIndex() {
        var s = MatusConfig.backgroundWidgets.media.style || "material"
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === s)
                return i
        }
        return 1
    }

    function backgroundIndex() {
        var mode = MatusConfig.backgroundWidgets.media.backgroundMode || "art"
        for (let i = 0; i < backgroundModel.length; i++) {
            if (backgroundModel[i].value === mode)
                return i
        }
        return 0
    }

    // --- Bindings ---
    title: "Media Player Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "Media Player"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.media.enabled
        iconName: "music_note"
        title: "Media player"
        subtitle: "Album-art player widget with synced lyrics"
        active: MatusConfig.backgroundWidgets.media.enabled
        checked: MatusConfig.backgroundWidgets.media.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.media.enabled = !MatusConfig.backgroundWidgets.media.enabled
            MatusLogger.log("Set", "Media widget enabled: " + MatusConfig.backgroundWidgets.media.enabled)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.media.enabled
        first: false
        last: false
        interactive: false
        iconName: "dashboard"
        title: "Card size"
        subtitle: "Art tile, row, square, wide or lyrics layout"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.sizeModel
                currentIndex: root.sizeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.media.sizeMode = root.sizeModel[index].value
                    MatusLogger.log("Set", "Media size: " + root.sizeModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.media.enabled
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
                    MatusConfig.backgroundWidgets.media.style = root.styleModel[index].value
                    MatusLogger.log("Set", "Media preset: " + root.styleModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.media.enabled && root.isGlass
        first: false
        last: false
        interactive: false
        iconName: "wallpaper"
        title: "Background"
        subtitle: "Blur album art thumbnail or desktop wallpaper"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.backgroundModel
                currentIndex: root.backgroundIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.media.backgroundMode = root.backgroundModel[index].value
                    MatusLogger.log("Set", "Media background: " + root.backgroundModel[index].value)
                }
            }
        ]
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.media.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.media.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.media.scale = newValue / 100
            MatusLogger.log("Set", "Media scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.media.scale = 1.0
            MatusLogger.log("Set", "Media scale reset to 100%")
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Media player settings — shared preset/background for every size variant.
HubPageBase {
    id: root

    // --- Models ---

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

    MatusConnectedRow {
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
        visible: root.isGlass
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
}

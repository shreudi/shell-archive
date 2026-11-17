pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components
import "../Components"

HubPageBase {
    id: root

    // --- Models ---
    readonly property var converterPresetModel: [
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
    function converterPresetIndex() {
        var s = MatusConfig.backgroundWidgets.imageConverter.style || "material"
        for (let i = 0; i < converterPresetModel.length; i++) {
            if (converterPresetModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "Image Converter Settings"
    isSubPage: true

    // --- Rows ---
    HubSectionHeader {
        first: true
        text: "Image Converter"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.imageConverter.enabled
        iconName: "swap_horiz"
        title: "Image converter"
        subtitle: "Drop images to batch-convert formats"
        active: MatusConfig.backgroundWidgets.imageConverter.enabled
        checked: MatusConfig.backgroundWidgets.imageConverter.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.imageConverter.enabled = !MatusConfig.backgroundWidgets.imageConverter.enabled
            MatusLogger.log("Set", "Image converter enabled: " + MatusConfig.backgroundWidgets.imageConverter.enabled)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.imageConverter.enabled
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Preset"
        subtitle: "Ambient glass reflection, frosted blur or solid Material surface"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.converterPresetModel
                currentIndex: root.converterPresetIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.imageConverter.style = root.converterPresetModel[index].value
                    MatusLogger.log("Set", "Image converter preset: " + root.converterPresetModel[index].value)
                }
            }
        ]
    }

    WidgetScaleSliderRow {
        visible: MatusConfig.backgroundWidgets.imageConverter.enabled
        first: false
        last: true
        scaleValue: MatusConfig.backgroundWidgets.imageConverter.scale ?? 1.0
        onScaleCommitted: function (newScale) {
            MatusConfig.backgroundWidgets.imageConverter.scale = newScale
            MatusLogger.log("Set", "Image converter scale: " + Math.round(newScale * 100) + "%")
        }
    }
}

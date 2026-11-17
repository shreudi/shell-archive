pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components
import "../Components"

// Custom free-text settings — enable toggle, content row, size and alignment.
HubPageBase {
    id: root

    readonly property var alignModel: [
        {
            "text": "Left",
            "value": "left"
        },
        {
            "text": "Center",
            "value": "center"
        },
        {
            "text": "Right",
            "value": "right"
        }
    ]

    readonly property var fontTypeModel: [
        {
            "text": "Regular",
            "value": "regular"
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
            "text": "Slanted",
            "value": "slanted"
        },
        {
            "text": "Smooth",
            "value": "smooth"
        }
    ]

    function keyIndex(model, key) {
        for (let i = 0; i < model.length; i++) {
            if (model[i].value === key)
                return i
        }
        return 0
    }

    // --- Bindings ---
    title: "Custom Text Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "Custom Text"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.customText.enabled
        iconName: "text_fields"
        title: "Custom text"
        subtitle: "Free text on the desktop, edited here"
        active: MatusConfig.backgroundWidgets.customText.enabled
        checked: MatusConfig.backgroundWidgets.customText.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.customText.enabled = !MatusConfig.backgroundWidgets.customText.enabled
            MatusLogger.log("Set", "Custom text enabled: " + MatusConfig.backgroundWidgets.customText.enabled)
        }
    }

    MatusTextInputRow {
        visible: MatusConfig.backgroundWidgets.customText.enabled
        first: false
        last: false
        title: "Content"
        iconName: "edit"
        active: isModified
        inputText: MatusConfig.backgroundWidgets.customText.content
        inputWidth: 340
        placeholderText: "Your text"
        isModified: MatusConfig.backgroundWidgets.customText.content !== ""
        onTextSubmitted: function (text) {
            MatusConfig.backgroundWidgets.customText.content = text
            MatusLogger.log("Set", "Custom text content updated")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.customText.content = ""
            MatusLogger.log("Set", "Custom text content cleared")
        }
    }

    MatusStepperRow {
        visible: MatusConfig.backgroundWidgets.customText.enabled
        first: false
        last: false
        title: "Font size"
        subtitle: "Pixel size of the free text"
        iconName: "format_size"
        suffix: "px"
        value: MatusConfig.backgroundWidgets.customText.fontSize
        from: 12
        to: 160
        stepSize: 2
        onValueModified: function (newValue) {
            var val = Math.max(12, Math.min(160, Math.round(newValue)))
            MatusConfig.backgroundWidgets.customText.fontSize = val
            MatusLogger.log("Set", "Custom text size: " + val + "px")
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.customText.enabled
        first: false
        last: false
        interactive: false
        iconName: "font_download"
        title: "Font style"
        subtitle: "Regular, bold, thin, slanted, or smooth typography"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.fontTypeModel
                currentIndex: root.keyIndex(root.fontTypeModel, MatusConfig.backgroundWidgets.customText.fontStyle || "regular")
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.customText.fontStyle = root.fontTypeModel[index].value
                    MatusLogger.log("Set", "Custom text font style: " + root.fontTypeModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.customText.enabled
        first: false
        last: false
        interactive: false
        iconName: "format_align_left"
        title: "Alignment"
        subtitle: "Text alignment inside the widget"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.alignModel
                currentIndex: root.keyIndex(root.alignModel, MatusConfig.backgroundWidgets.customText.alignment)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.customText.alignment = root.alignModel[index].value
                    MatusLogger.log("Set", "Custom text alignment: " + root.alignModel[index].value)
                }
            }
        ]
    }

    WidgetScaleSliderRow {
        visible: MatusConfig.backgroundWidgets.customText.enabled
        first: false
        last: true
        scaleValue: MatusConfig.backgroundWidgets.customText.scale ?? 1.0
        onScaleCommitted: function (newScale) {
            MatusConfig.backgroundWidgets.customText.scale = newScale
            MatusLogger.log("Set", "Custom text scale: " + Math.round(newScale * 100) + "%")
        }
    }
}

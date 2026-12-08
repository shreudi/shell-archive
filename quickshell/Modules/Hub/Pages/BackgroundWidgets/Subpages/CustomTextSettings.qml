pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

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

    // One input row per line; content is stored "\n"-joined
    readonly property var contentLines: {
        const c = MatusConfig.backgroundWidgets.customText.content
        return c.length > 0 ? c.split("\n") : [""]
    }

    function keyIndex(model, key) {
        for (let i = 0; i < model.length; i++) {
            if (model[i].value === key)
                return i
        }
        return 0
    }

    function commitLines(lines) {
        MatusConfig.commitPathValue("backgroundWidgets.customText.content", lines.join("\n"))
        MatusLogger.log("Set", "Custom text content updated")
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
        configKey: "backgroundWidgets.customText.enabled"
        iconName: "text_fields"
        title: "Custom text"
        subtitle: "Free text on the desktop, edited here"
        active: MatusConfig.backgroundWidgets.customText.enabled
        checked: MatusConfig.backgroundWidgets.customText.enabled
    }

    // One input row per content line
    Repeater {
        model: root.contentLines.length

        MatusTextInputRow {
            id: lineRow

            required property int index

            visible: MatusConfig.backgroundWidgets.customText.enabled
            title: lineRow.index === 0 ? "Content" : "Line " + (lineRow.index + 1)
            iconName: "edit"
            active: (root.contentLines[lineRow.index] ?? "") !== ""
            inputText: root.contentLines[lineRow.index] ?? ""
            placeholderText: "Your text"
            showReset: false

            onTextSubmitted: function (text) {
                const lines = root.contentLines.slice()
                lines[lineRow.index] = text
                root.commitLines(lines)
            }

            rightChildren: [
                MatusIconButton {
                    visible: root.contentLines.length > 1
                    iconName: "close"

                    onClicked: {
                        const lines = root.contentLines.slice()
                        lines.splice(lineRow.index, 1)
                        root.commitLines(lines)
                    }
                }
            ]
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.customText.enabled
        interactive: false
        iconName: "playlist_add"
        title: "Lines"
        subtitle: "Each line renders as its own row on the desktop"
        active: true

        rightChildren: [
            MatusButton {
                size: MatusButton.Size.S
                text: "Add line"
                iconName: "add"
                onClicked: root.commitLines(root.contentLines.concat([""]))
            }
        ]
    }

    MatusStepperRow {
        visible: MatusConfig.backgroundWidgets.customText.enabled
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
        interactive: false
        iconName: "font_download"
        title: "Font style"
        subtitle: "Regular, bold, thin, slanted, or smooth typography"
        active: true

        rightChildren: [
            MatusSplitButton {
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
}

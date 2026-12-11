pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Models ---
    readonly property var orientationModel: [
        {
            "text": "Vertical",
            "value": "vertical"
        },
        {
            "text": "Horizontal",
            "value": "horizontal"
        }
    ]

    readonly property var pixelFontModel: [
        {
            "text": "Google Sans Flex",
            "value": "gsans"
        },
        {
            "text": "Titan One",
            "value": "titan"
        }
    ]

    // --- Index helpers ---
    function orientationIndex() {
        var s = MatusConfig.backgroundWidgets.clock.pixel.orientation
        for (let i = 0; i < orientationModel.length; i++) {
            if (orientationModel[i].value === s)
                return i
        }
        return 0
    }

    function pixelFontIndex() {
        var s = MatusConfig.backgroundWidgets.clock.pixel.font
        for (let i = 0; i < pixelFontModel.length; i++) {
            if (pixelFontModel[i].value === s)
                return i
        }
        return 0
    }

    // --- Bindings ---
    title: "Pixel Clock Settings"
    isSubPage: true

    // --- Rows ---
    HubSectionHeader {
        first: true
        text: "Pixel Clock"
    }

    MatusToggleRow {
        configKey: "backgroundWidgets.clock.pixel.enabled"
        iconName: "pin"
        title: "Pixel clock"
        subtitle: "Google Pixel-style large digit typography"
        active: MatusConfig.backgroundWidgets.clock.pixel.enabled
        checked: MatusConfig.backgroundWidgets.clock.pixel.enabled
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.pixel.enabled
        interactive: false
        iconName: "swap_vert"
        title: "Digit layout"
        subtitle: "Stacked 2x2 grid or single horizontal row"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.orientationModel
                currentIndex: root.orientationIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.pixel.orientation = root.orientationModel[index].value
                    MatusLogger.log("Set", "Pixel clock orientation: " + root.orientationModel[index].value)
                }
            }
        ]
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.pixel.enabled
        iconName: "palette"
        title: "Soft color"
        subtitle: "Tonal role for dimmed digits and secondary elements"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.pixel.softColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.pixel.softColor = value
            MatusLogger.log("Set", "Pixel clock soft color: " + value)
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.pixel.enabled
        iconName: "palette"
        title: "Bold color"
        subtitle: "Tonal role for active digits and high-emphasis elements"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.pixel.boldColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.pixel.boldColor = value
            MatusLogger.log("Set", "Pixel clock bold color: " + value)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.pixel.enabled
        interactive: false
        iconName: "text_fields"
        title: "Typography"
        subtitle: "Display typeface for digit rendering"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.pixelFontModel
                currentIndex: root.pixelFontIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.pixel.font = root.pixelFontModel[index].value
                    MatusLogger.log("Set", "Pixel clock font: " + root.pixelFontModel[index].value)
                }
            }
        ]
    }
}

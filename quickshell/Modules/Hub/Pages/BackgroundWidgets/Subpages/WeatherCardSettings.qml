pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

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
            "text": "1×3",
            "value": "1x3"
        },
        {
            "text": "2×3",
            "value": "2x3"
        }
    ]

    readonly property var backdropModel: [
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

    readonly property bool cardMaterialMode: MatusConfig.backgroundWidgets.weather.card.enabled && MatusConfig.backgroundWidgets.weather.card.style === "material"

    // --- Index helpers ---
    function cardSizeIndex() {
        var s = MatusConfig.backgroundWidgets.weather.card.sizeMode
        for (let i = 0; i < root.sizeModel.length; i++) {
            if (root.sizeModel[i].value === s)
                return i
        }
        return 2
    }

    function cardBackdropIndex() {
        var s = MatusConfig.backgroundWidgets.weather.card.style || "material"
        for (let i = 0; i < root.backdropModel.length; i++) {
            if (root.backdropModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "Weather Card Settings"
    isSubPage: true

    // --- Rows ---
    HubSectionHeader {
        first: true
        text: "Weather Card"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.weather.card.enabled
        iconName: "cloud"
        title: "Weather card"
        subtitle: "Detailed multi-metric weather card layout"
        active: MatusConfig.backgroundWidgets.weather.card.enabled
        checked: MatusConfig.backgroundWidgets.weather.card.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.weather.card.enabled = !MatusConfig.backgroundWidgets.weather.card.enabled
            MatusLogger.log("Set", "Weather card enabled: " + MatusConfig.backgroundWidgets.weather.card.enabled)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.weather.card.enabled
        first: false
        last: false
        interactive: false
        iconName: "aspect_ratio"
        title: "Card size"
        subtitle: "Choose the widget footprint on the desktop canvas"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.sizeModel
                currentIndex: root.cardSizeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.weather.card.sizeMode = root.sizeModel[index].value
                    MatusLogger.log("Set", "Weather card size: " + root.sizeModel[index].value)
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.weather.card.enabled
        first: false
        last: false
        interactive: false
        iconName: "blur_on"
        title: "Card backdrop"
        subtitle: "Ambient glass reflection or solid Material surface"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.backdropModel
                currentIndex: root.cardBackdropIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.weather.card.style = root.backdropModel[index].value
                    MatusLogger.log("Set", "Weather card backdrop: " + root.backdropModel[index].value)
                }
            }
        ]
    }

    ColorPaletteGrid {
        visible: root.cardMaterialMode
        iconName: "palette"
        title: "Card background"
        subtitle: "Matugen role for the card surface"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.weather.card.backgroundColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.weather.card.backgroundColor = value
            MatusLogger.log("Set", "Weather card background: " + value)
        }
    }

    ColorPaletteGrid {
        visible: root.cardMaterialMode
        last: false
        iconName: "palette"
        title: "Card accent"
        subtitle: "Matugen role for temperature, icons and highlights"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.weather.card.accentColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.weather.card.accentColor = value
            MatusLogger.log("Set", "Weather card accent: " + value)
        }
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.weather.card.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.weather.card.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.weather.card.scale = newValue / 100
            MatusLogger.log("Set", "Weather card scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.weather.card.scale = 1.0
            MatusLogger.log("Set", "Weather card scale reset to 100%")
        }
    }
}

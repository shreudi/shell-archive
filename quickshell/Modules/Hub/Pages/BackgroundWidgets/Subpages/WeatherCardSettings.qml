pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Models ---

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

    readonly property bool cardMaterialMode: MatusConfig.backgroundWidgets.weather.card.style === "material"

    // --- Index helpers ---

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

    MatusConnectedRow {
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
}

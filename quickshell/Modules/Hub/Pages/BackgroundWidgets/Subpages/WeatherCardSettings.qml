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

    readonly property bool showExpandedToggle: MatusConfig.backgroundWidgets.weather.card.enabled && (MatusConfig.backgroundWidgets.weather.card.sizeMode === "1x3" || MatusConfig.backgroundWidgets.weather.card.sizeMode === "2x3")

    // --- Index helpers ---
    function cardBackdropIndex() {
        var s = MatusConfig.backgroundWidgets.weather.card.style || "material";
        for (let i = 0; i < root.backdropModel.length; i++) {
            if (root.backdropModel[i].value === s)
                return i;
        }
        return 1;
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
            MatusConfig.backgroundWidgets.weather.card.enabled = !MatusConfig.backgroundWidgets.weather.card.enabled;
            MatusLogger.log("Set", "Weather card enabled: " + MatusConfig.backgroundWidgets.weather.card.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.weather.card.enabled
        first: false
        last: !root.cardMaterialMode && !root.showExpandedToggle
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
                    MatusConfig.backgroundWidgets.weather.card.style = root.backdropModel[index].value;
                    MatusLogger.log("Set", "Weather card backdrop: " + root.backdropModel[index].value);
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
            MatusConfig.backgroundWidgets.weather.card.backgroundColor = value;
            MatusLogger.log("Set", "Weather card background: " + value);
        }
    }

    ColorPaletteGrid {
        visible: root.cardMaterialMode
        last: !root.showExpandedToggle
        iconName: "palette"
        title: "Card accent"
        subtitle: "Matugen role for temperature, icons and highlights"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.weather.card.accentColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.weather.card.accentColor = value;
            MatusLogger.log("Set", "Weather card accent: " + value);
        }
    }

    MatusToggleRow {
        visible: root.showExpandedToggle
        first: false
        last: true
        iconName: "open_in_full"
        title: "Expanded metric grid"
        subtitle: "Grow the card into a 2x3 six-tile grid"
        active: MatusConfig.backgroundWidgets.weather.card.sizeMode === "2x3" || MatusConfig.backgroundWidgets.weather.card.expanded
        checked: MatusConfig.backgroundWidgets.weather.card.sizeMode === "2x3" || MatusConfig.backgroundWidgets.weather.card.expanded
        onToggled: {
            const willExpand = !(MatusConfig.backgroundWidgets.weather.card.sizeMode === "2x3" || MatusConfig.backgroundWidgets.weather.card.expanded);
            MatusConfig.backgroundWidgets.weather.card.sizeMode = willExpand ? "2x3" : "1x3";
            MatusConfig.backgroundWidgets.weather.card.expanded = willExpand;
            MatusLogger.log("Set", "Weather card expanded: " + willExpand);
        }
    }
}

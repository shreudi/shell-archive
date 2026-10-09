pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Weather settings — enable toggles and customization for Pill and Card weather widgets. Inline section of BackgroundWidgetsSettings (not a sub-page).
Column {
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

    readonly property bool pillMaterialMode: MatusConfig.backgroundWidgets.weather.pill.enabled && (MatusConfig.backgroundWidgets.weather.pill.backdropMode === "material" || !MatusConfig.backgroundWidgets.weather.pill.backdropMode)
    readonly property bool cardMaterialMode: MatusConfig.backgroundWidgets.weather.card.enabled && MatusConfig.backgroundWidgets.weather.card.backdropMode === "material"
    readonly property bool showExpandedToggle: MatusConfig.backgroundWidgets.weather.card.enabled && MatusConfig.backgroundWidgets.weather.card.sizeMode === "1x3"

    // --- Index helpers ---
    function pillBackdropIndex() {
        var s = MatusConfig.backgroundWidgets.weather.pill.backdropMode || "material";
        for (let i = 0; i < root.backdropModel.length; i++) {
            if (root.backdropModel[i].value === s)
                return i;
        }
        return 1;
    }

    function cardBackdropIndex() {
        var s = MatusConfig.backgroundWidgets.weather.card.backdropMode || "glass";
        for (let i = 0; i < root.backdropModel.length; i++) {
            if (root.backdropModel[i].value === s)
                return i;
        }
        return 0;
    }

    // --- Bindings ---
    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    // --- Rows ---
    HubSectionHeader {
        first: false
        text: "Weather"
    }

    // --- Weather Pill ---
    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.weather.pill.enabled
        iconName: "partly_cloudy_day"
        title: "Weather pill"
        subtitle: "Compact circular weather pill tile"
        active: MatusConfig.backgroundWidgets.weather.pill.enabled
        checked: MatusConfig.backgroundWidgets.weather.pill.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.weather.pill.enabled = !MatusConfig.backgroundWidgets.weather.pill.enabled;
            MatusLogger.log("Set", "Weather pill enabled: " + MatusConfig.backgroundWidgets.weather.pill.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.weather.pill.enabled
        first: false
        last: !root.pillMaterialMode
        interactive: false
        iconName: "blur_on"
        title: "Pill backdrop"
        subtitle: "Ambient glass reflection, frosted blur or solid Material surface"
        active: true
        rightChildren: [
            MatusConnectedButton {
                model: root.backdropModel
                currentIndex: root.pillBackdropIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.weather.pill.backdropMode = root.backdropModel[index].value;
                    MatusLogger.log("Set", "Weather pill backdrop: " + root.backdropModel[index].value);
                }
            }
        ]
    }

    ColorPaletteGrid {
        visible: root.pillMaterialMode
        iconName: "palette"
        title: "Pill background"
        subtitle: "Matugen role for the pill surface"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.weather.pill.backgroundColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.weather.pill.backgroundColor = value;
            MatusLogger.log("Set", "Weather pill background: " + value);
        }
    }

    ColorPaletteGrid {
        visible: root.pillMaterialMode
        last: true
        iconName: "palette"
        title: "Pill accent"
        subtitle: "Matugen role for the condition icon and temperature"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.weather.pill.accentColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.weather.pill.accentColor = value;
            MatusLogger.log("Set", "Weather pill accent: " + value);
        }
    }

    // --- Weather Card ---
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
                    MatusConfig.backgroundWidgets.weather.card.backdropMode = root.backdropModel[index].value;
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
        active: MatusConfig.backgroundWidgets.weather.card.expanded
        checked: MatusConfig.backgroundWidgets.weather.card.expanded
        onToggled: {
            MatusConfig.backgroundWidgets.weather.card.expanded = !MatusConfig.backgroundWidgets.weather.card.expanded;
            MatusLogger.log("Set", "Weather card expanded: " + MatusConfig.backgroundWidgets.weather.card.expanded);
        }
    }
}

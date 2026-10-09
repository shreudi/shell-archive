pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Weather settings — enable toggle, style switch (pill/card) and per-mode color rows. Inline section of BackgroundWidgetsSettings (not a sub-page).
Column {
    id: root

    // --- Models ---
    readonly property var weatherStyleModel: [
        {
            "text": "Pill",
            "value": "pill"
        },
        {
            "text": "Card",
            "value": "card"
        }
    ]
    readonly property var cardBackdropModel: [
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
    readonly property bool cardMode: MatusConfig.backgroundWidgets.weather.enabled && MatusConfig.backgroundWidgets.weather.style === "card"
    readonly property bool pillMode: MatusConfig.backgroundWidgets.weather.enabled && MatusConfig.backgroundWidgets.weather.style === "pill"
    readonly property bool cardGlassMode: root.cardMode && (MatusConfig.backgroundWidgets.weather.card.backdropMode === "glass" || !MatusConfig.backgroundWidgets.weather.card.backdropMode)
    readonly property bool cardBlurMode: root.cardMode && MatusConfig.backgroundWidgets.weather.card.backdropMode === "blur"
    readonly property bool cardMaterialMode: root.cardMode && MatusConfig.backgroundWidgets.weather.card.backdropMode === "material"
    readonly property bool pillGlassMode: root.pillMode && MatusConfig.backgroundWidgets.weather.pill.backdropMode === "glass"
    readonly property bool pillBlurMode: root.pillMode && MatusConfig.backgroundWidgets.weather.pill.backdropMode === "blur"
    readonly property bool pillMaterialMode: root.pillMode && (MatusConfig.backgroundWidgets.weather.pill.backdropMode === "material" || !MatusConfig.backgroundWidgets.weather.pill.backdropMode)
    readonly property bool showExpandedToggle: root.cardMode && MatusConfig.backgroundWidgets.weather.card.sizeMode === "1x3"

    // --- Index helpers ---
    function weatherStyleIndex() {
        var s = MatusConfig.backgroundWidgets.weather.style;
        for (let i = 0; i < root.weatherStyleModel.length; i++) {
            if (root.weatherStyleModel[i].value === s)
                return i;
        }
        return 0;
    }

    function cardBackdropIndex() {
        var s = MatusConfig.backgroundWidgets.weather.card.backdropMode || "glass";
        for (let i = 0; i < root.cardBackdropModel.length; i++) {
            if (root.cardBackdropModel[i].value === s)
                return i;
        }
        return 0;
    }

    function pillBackdropIndex() {
        var s = MatusConfig.backgroundWidgets.weather.pill.backdropMode || "material";
        for (let i = 0; i < root.cardBackdropModel.length; i++) {
            if (root.cardBackdropModel[i].value === s)
                return i;
        }
        return 1;
    }

    // --- Bindings ---
    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    // --- Rows ---
    HubSectionHeader {
        first: false
        text: "Weather"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.weather.enabled
        iconName: "partly_cloudy_day"
        title: "Weather"
        subtitle: "Desktop weather widget"
        active: MatusConfig.backgroundWidgets.weather.enabled
        checked: MatusConfig.backgroundWidgets.weather.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.weather.enabled = !MatusConfig.backgroundWidgets.weather.enabled;
            MatusLogger.log("Set", "Weather widget enabled: " + MatusConfig.backgroundWidgets.weather.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.weather.enabled
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Style"
        subtitle: "Compact pill or detailed card layout"
        active: true
        rightChildren: [
            MatusConnectedButton {
                model: root.weatherStyleModel
                currentIndex: root.weatherStyleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.weather.style = root.weatherStyleModel[index].value;
                    MatusLogger.log("Set", "Weather widget style: " + root.weatherStyleModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: root.cardMode
        first: false
        last: !root.cardMaterialMode && !root.showExpandedToggle
        interactive: false
        iconName: "blur_on"
        title: "Card backdrop"
        subtitle: "Ambient glass reflection or solid Material surface"
        active: true
        rightChildren: [
            MatusConnectedButton {
                model: root.cardBackdropModel
                currentIndex: root.cardBackdropIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.weather.card.backdropMode = root.cardBackdropModel[index].value;
                    MatusLogger.log("Set", "Weather card backdrop: " + root.cardBackdropModel[index].value);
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

    MatusConnectedRow {
        visible: root.pillMode
        first: false
        last: !root.pillMaterialMode
        interactive: false
        iconName: "blur_on"
        title: "Pill backdrop"
        subtitle: "Ambient glass reflection, blur, or solid Material surface"
        active: true
        rightChildren: [
            MatusConnectedButton {
                model: root.cardBackdropModel
                currentIndex: root.pillBackdropIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.weather.pill.backdropMode = root.cardBackdropModel[index].value;
                    MatusLogger.log("Set", "Weather pill backdrop: " + root.cardBackdropModel[index].value);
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
        visible: root.pillMode
        last: true
        iconName: "palette"
        title: "Pill accent"
        subtitle: "Matugen role for temperature and the condition icon"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.weather.pill.accentColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.weather.pill.accentColor = value;
            MatusLogger.log("Set", "Weather pill accent: " + value);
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

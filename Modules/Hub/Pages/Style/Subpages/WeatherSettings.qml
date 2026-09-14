pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Weather settings — enable toggle, style switch (pill/card) and card-specific rows. Inline section of BackgroundWidgetsSettings (not a sub-page).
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
    readonly property bool showExpandedToggle: MatusConfig.backgroundWidgets.weather.enabled && MatusConfig.backgroundWidgets.weather.style === "card" && MatusConfig.backgroundWidgets.weather.card.sizeMode === "1x3"

    // --- Index helpers ---
    function weatherStyleIndex() {
        var s = MatusConfig.backgroundWidgets.weather.style;
        for (let i = 0; i < root.weatherStyleModel.length; i++) {
            if (root.weatherStyleModel[i].value === s)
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
        last: !root.showExpandedToggle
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

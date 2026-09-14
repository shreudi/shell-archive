pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Weather settings — enable toggle and expanded-grid toggle. Inline section of BackgroundWidgetsSettings (not a sub-page).
Column {
    id: root

    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    HubSectionHeader {
        first: false
        text: "Weather"
    }

    MatusToggleRow {
        first: true
        last: !(MatusConfig.backgroundWidgets.weather.enabled && MatusConfig.backgroundWidgets.weather.sizeMode === "1x3")
        iconName: "partly_cloudy_day"
        title: "Weather card"
        subtitle: "Temperature and condition card on the desktop"
        active: MatusConfig.backgroundWidgets.weather.enabled
        checked: MatusConfig.backgroundWidgets.weather.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.weather.enabled = !MatusConfig.backgroundWidgets.weather.enabled;
            MatusLogger.log("Set", "Weather widget enabled: " + MatusConfig.backgroundWidgets.weather.enabled);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.weather.enabled && MatusConfig.backgroundWidgets.weather.sizeMode === "1x3"
        first: false
        last: true
        iconName: "open_in_full"
        title: "Expanded metric grid"
        subtitle: "Grow the card into a 2x3 six-tile grid"
        active: MatusConfig.backgroundWidgets.weather.expanded
        checked: MatusConfig.backgroundWidgets.weather.expanded
        onToggled: {
            MatusConfig.backgroundWidgets.weather.expanded = !MatusConfig.backgroundWidgets.weather.expanded;
            MatusLogger.log("Set", "Weather expanded: " + MatusConfig.backgroundWidgets.weather.expanded);
        }
    }
}

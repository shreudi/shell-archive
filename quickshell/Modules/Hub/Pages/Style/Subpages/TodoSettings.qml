pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

// Todo settings — enable toggle only (list editing lives on the widget).
// Inline section of BackgroundWidgetsSettings (not a sub-page).
Column {
    id: root

    // --- Bindings ---

    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    // --- Rows ---

    HubSectionHeader {
        first: false
        text: "To-Do"
    }

    MatusToggleRow {
        first: true
        last: true
        iconName: "checklist"
        title: "To-do list"
        subtitle: "Checklist widget backed by the shared task store"
        active: MatusConfig.backgroundWidgets.todo.enabled
        checked: MatusConfig.backgroundWidgets.todo.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.todo.enabled = !MatusConfig.backgroundWidgets.todo.enabled;
            MatusLogger.log("Set", "Todo enabled: " + MatusConfig.backgroundWidgets.todo.enabled);
        }
    }
}

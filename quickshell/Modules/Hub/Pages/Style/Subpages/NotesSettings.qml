pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

// Notes settings — enable toggle only (note editing lives on the widget).
// Inline section of BackgroundWidgetsSettings (not a sub-page).
Column {
    id: root

    // --- Bindings ---

    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    // --- Rows ---

    HubSectionHeader {
        first: false
        text: "Notes"
    }

    MatusToggleRow {
        first: true
        last: true
        iconName: "sticky_note_2"
        title: "Sticky notes"
        subtitle: "Notes widget backed by the shared notes store"
        active: MatusConfig.backgroundWidgets.notes.enabled
        checked: MatusConfig.backgroundWidgets.notes.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.notes.enabled = !MatusConfig.backgroundWidgets.notes.enabled;
            MatusLogger.log("Set", "Notes enabled: " + MatusConfig.backgroundWidgets.notes.enabled);
        }
    }
}

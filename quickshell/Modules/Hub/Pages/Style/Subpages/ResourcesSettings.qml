pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

// Resources settings — enable toggle and vertical layout switch. Inline
// section of BackgroundWidgetsSettings (not a sub-page).
Column {
    id: root

    // --- Bindings ---

    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    // --- Rows ---

    HubSectionHeader {
        first: false
        text: "Resources"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.resources.enabled
        iconName: "memory"
        title: "System resources"
        subtitle: "CPU, RAM and battery/disk stat cards"
        active: MatusConfig.backgroundWidgets.resources.enabled
        checked: MatusConfig.backgroundWidgets.resources.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.resources.enabled = !MatusConfig.backgroundWidgets.resources.enabled;
            MatusLogger.log("Set", "Resources enabled: " + MatusConfig.backgroundWidgets.resources.enabled);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.resources.enabled
        first: false
        last: true
        iconName: "view_column"
        title: "Vertical layout"
        subtitle: "Stack the three stat cards instead of a row"
        active: MatusConfig.backgroundWidgets.resources.vertical
        checked: MatusConfig.backgroundWidgets.resources.vertical
        onToggled: {
            MatusConfig.backgroundWidgets.resources.vertical = !MatusConfig.backgroundWidgets.resources.vertical;
            MatusLogger.log("Set", "Resources vertical: " + MatusConfig.backgroundWidgets.resources.vertical);
        }
    }
}

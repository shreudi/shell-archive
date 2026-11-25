import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

// fillWidth sizes the section from the layout column — a plain width binding
// would circularize against the positioner's implicit-width computation.
ColumnLayout {
    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    HubSectionHeader {
        first: false
        text: "OSD"
    }

    MatusToggleRow {
        first: true
        last: true
        iconName: "fullscreen"
        title: "Show in fullscreen"
        subtitle: !enabled ? "Unavailable while Game Mode hides shell on fullscreen" : (checked ? "OSD appears in fullscreen" : "OSD hidden while in fullscreen")
        active: checked
        checked: MatusConfig.appearance.osdFullscreenPopups
        enabled: !MatusGamemodeService.isLocked("fullscreen")
        onToggled: {
            MatusConfig.appearance.osdFullscreenPopups = !MatusConfig.appearance.osdFullscreenPopups
            MatusLogger.log("Set", "Fullscreen OSD " + (MatusConfig.appearance.osdFullscreenPopups ? "enabled" : "disabled"))
        }
    }
}

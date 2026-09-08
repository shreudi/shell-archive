import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub.Components

// fillWidth sizes the section from the layout column — a plain width binding
// would circularize against the positioner's implicit-width computation.
Column {
    Layout.fillWidth: true
    spacing: 0

    HubSectionHeader {
        first: true
        text: "Notifications"
    }

    MatusToggleRow {
        first: true
        last: true
        iconName: "fullscreen"
        title: "Show in fullscreen"
        // Overrides both Direct Scanout and Disable Shell on Fullscreen
        subtitle: checked ? "Popups appear in fullscreen (forces Direct Scanout and Disable Shell on Fullscreen off)" : "Popups hidden while in fullscreen"
        active: checked
        checked: MatusConfig.notifFullscreenPopups
        onToggled: {
            MatusConfig.notifFullscreenPopups = !MatusConfig.notifFullscreenPopups;
            MatusLogger.log("Set", "Fullscreen popups " + (MatusConfig.notifFullscreenPopups ? "enabled" : "disabled"));
        }
    }
}

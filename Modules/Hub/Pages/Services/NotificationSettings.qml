import QtQuick
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub.Components

Column {
    width: parent.width
    spacing: 0

    HubSectionHeader {
        first: true
        text: "Notifications"
    }

    MatusConnectedToggleRow {
        first: true
        last: true
        iconName: "fullscreen"
        title: "Show in fullscreen"
        subtitle: checked ? "Notification popups appear while in fullscreen" : "Notification popups hidden while in fullscreen"
        active: checked
        checked: MatusConfig.notifFullscreenPopups
        onToggled: {
            MatusConfig.notifFullscreenPopups = !MatusConfig.notifFullscreenPopups;
            MatusLogger.log("Set", "Fullscreen popups " + (MatusConfig.notifFullscreenPopups ? "enabled" : "disabled"));
        }
    }
}

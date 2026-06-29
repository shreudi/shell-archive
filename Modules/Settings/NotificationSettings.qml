import qs.Components.Buttons
import qs.Components.Rows
import qs.Core
import QtQuick

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Notifications"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }

    MatusSettingsRow {
        iconName: "fullscreen"
        title: "Show in fullscreen"
        subtitle: notifFullscreenToggle.checked ? "Notification popups appear while in fullscreen" : "Notification popups hidden while in fullscreen"
        active: notifFullscreenToggle.checked

        MatusToggleSwitch {
            id: notifFullscreenToggle

            checked: MatusConfig.notifFullscreenPopups
            onToggled: {
                MatusConfig.notifFullscreenPopups = !MatusConfig.notifFullscreenPopups;
                MatusLogger.log("Set", "Fullscreen popups " + (MatusConfig.notifFullscreenPopups ? "enabled" : "disabled"));
            }
        }
    }
}

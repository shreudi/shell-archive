pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Services.Components

HubPageBase {
    id: root

    title: "Notification Settings"
    isSubPage: true

    // Settings
    HubSectionHeader {
        first: true
        text: "Settings"
    }

    // Popup behavior
    NotifPositionOption {
        first: true
        last: false
        tone: root.tone
        position: MatusConfig.appearance.notifPosition
        onPositionSelected: function (position) {
            MatusConfig.appearance.notifPosition = position
            MatusLogger.log("Set", "Notification popup position: " + position)
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "fullscreen"
        title: "Show in fullscreen"
        subtitle: !enabled ? "Unavailable while Game Mode hides shell on fullscreen" : (checked ? "Popups appear in fullscreen" : "Popups hidden while in fullscreen")
        active: checked
        checked: MatusConfig.appearance.notifFullscreenPopups
        enabled: !MatusGamemodeService.isLocked("fullscreen")
        onToggled: {
            MatusConfig.appearance.notifFullscreenPopups = !MatusConfig.appearance.notifFullscreenPopups
            MatusLogger.log("Set", "Fullscreen popups " + (MatusConfig.appearance.notifFullscreenPopups ? "enabled" : "disabled"))
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "notifications_off"
        iconActiveName: "notifications"
        title: "Do Not Disturb"
        subtitle: MatusNotificationService.dndEnabled ? "Popups silenced (notifications still be saved in history)" : "Popups appear as they arrive"
        active: MatusNotificationService.dndEnabled
        checked: MatusNotificationService.dndEnabled
        onToggled: MatusNotificationService.toggleDnd()
    }

    MatusToggleRow {
        first: false
        last: true
        iconName: "priority"
        title: "Always show critical"
        subtitle: checked ? "Critical popups bypass DND and fullscreen" : "Critical popups follow DND and fullscreen rules"
        active: checked
        checked: MatusConfig.appearance.showCriticalAlways
        onToggled: {
            MatusConfig.appearance.showCriticalAlways = !MatusConfig.appearance.showCriticalAlways
            MatusLogger.log("Set", "Critical always popups " + (MatusConfig.appearance.showCriticalAlways ? "enabled" : "disabled"))
        }
    }

    // Sound Effects
    HubSectionHeader {
        text: "Sound Effects"
    }

    MatusSliderRow {
        first: true
        last: true
        updateOnRelease: true
        iconName: value === 0 ? "volume_off" : "volume_up"
        title: "Sound effects volume"
        subtitle: value === 0 ? "Sound effects muted" : "System and notification sound level"
        value: MatusConfig.services.sound.volume
        minValue: 0
        maxValue: 100
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newVal) {
            MatusConfig.services.sound.volume = newVal
        }
        onResetClicked: {
            MatusConfig.services.sound.volume = 100
        }
    }
}

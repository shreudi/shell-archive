import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

// fillWidth sizes the section from the layout column — a plain width binding
// would circularize against the positioner's implicit-width computation.
Column {
    Layout.fillWidth: true
    spacing: 0

    HubSectionHeader {
        first: false
        text: "Notifications"
    }

    MatusToggleRow {
        first: true
        last: false
        iconName: "fullscreen"
        title: "Show in fullscreen"
        subtitle: !enabled ? "Unavailable while Game Mode hides shell on fullscreen" : (checked ? "Popups appear in fullscreen" : "Popups hidden while in fullscreen")
        active: checked
        checked: MatusConfig.appearance.notifFullscreenPopups
        enabled: !MatusGamemodeService.isLocked("fullscreen")
        onToggled: {
            MatusConfig.appearance.notifFullscreenPopups = !MatusConfig.appearance.notifFullscreenPopups;
            MatusLogger.log("Set", "Fullscreen popups " + (MatusConfig.appearance.notifFullscreenPopups ? "enabled" : "disabled"));
        }
    }

    MatusToggleRow {
        first: false
        last: false
        iconName: "priority"
        title: "Always show critical"
        subtitle: checked ? "Critical popups bypass DND and fullscreen" : "Critical popups follow DND and fullscreen rules"
        active: checked
        checked: MatusConfig.appearance.showCriticalAlways
        onToggled: {
            MatusConfig.appearance.showCriticalAlways = !MatusConfig.appearance.showCriticalAlways;
            MatusLogger.log("Set", "Critical always popups " + (MatusConfig.appearance.showCriticalAlways ? "enabled" : "disabled"));
        }
    }

    MatusSliderRow {
        first: false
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
            MatusConfig.services.sound.volume = newVal;
        }
        onResetClicked: {
            MatusConfig.services.sound.volume = 100;
        }
    }
}

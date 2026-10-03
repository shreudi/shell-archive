import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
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

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        iconName: "open_with"
        title: "Popup position"
        active: true
        subtitle: "Popups stack in the " + MatusConfig.appearance.notifPosition.replace("-", " ") + " screen corner"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Top Right", "Top Left", "Bottom Right", "Bottom Left"]
                currentIndex: MatusConfig.appearance.notifPosition === "top-right" ? 0 : MatusConfig.appearance.notifPosition === "top-left" ? 1 : MatusConfig.appearance.notifPosition === "bottom-left" ? 3 : 2
                onSelected: function (index) {
                    const pos = index === 0 ? "top-right" : index === 1 ? "top-left" : index === 3 ? "bottom-left" : "bottom-right";
                    MatusConfig.appearance.notifPosition = pos;
                    MatusLogger.log("Set", "Notification popup position: " + pos);
                }
            }
        ]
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

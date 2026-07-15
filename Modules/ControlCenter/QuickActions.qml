import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services as MatusServices
import qs.Components.Buttons

ColumnLayout {
    id: root

    // --- Public API ---
    property var settingsToggleFn: null

    // --- Signals --
    signal closeRequested

    width: parent.width
    spacing: Theming.spacingSm

    // Settings + Night Light actions
    RowLayout {
        Layout.fillWidth: true
        spacing: Theming.spacingSm

        MatusButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            size: MatusButton.Size.L
            iconName: "settings"
            text: "Settings"
            onClicked: {
                root.closeRequested();
                if (root.settingsToggleFn)
                    root.settingsToggleFn();
            }
        }

        MatusButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            size: MatusButton.Size.L
            iconName: MatusServices.MatusNightLightService.nightLightEnabled ? "bedtime" : "bedtime_off"
            text: "Night Light"
            active: MatusServices.MatusNightLightService.nightLightEnabled
            onClicked: MatusServices.MatusNightLightService.toggle()
        }
    }

    // Keep Awake + DND actions
    RowLayout {
        Layout.fillWidth: true
        spacing: Theming.spacingSm

        MatusButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            size: MatusButton.Size.L
            iconName: MatusServices.MatusIdleService.idleInhibited ? "coffee" : "flashlight_off"
            text: "Keep Awake"
            active: MatusServices.MatusIdleService.idleInhibited
            onClicked: MatusServices.MatusIdleService.toggle()
        }

        MatusButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            size: MatusButton.Size.L
            iconName: MatusServices.MatusNotificationService.dndEnabled ? "do_not_disturb_on" : "do_not_disturb_off"
            text: "DND"
            active: MatusServices.MatusNotificationService.dndEnabled
            onClicked: MatusServices.MatusNotificationService.toggleDnd()
        }
    }
}

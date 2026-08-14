import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons

ColumnLayout {
    id: root

    // --- Public API ---
    property var hubToggleFn: null

    // --- Signals ---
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
                if (root.hubToggleFn)
                    root.hubToggleFn();
            }
        }

        MatusButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            size: MatusButton.Size.L
            iconName: MatusNightLightService.nightLightEnabled ? "bedtime" : "bedtime_off"
            text: "Night Light"
            active: MatusNightLightService.nightLightEnabled
            onClicked: MatusNightLightService.toggle()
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
            iconName: MatusIdleService.idleInhibited ? "coffee" : "sleep_score"
            text: "Keep Awake"
            active: MatusIdleService.idleInhibited
            onClicked: MatusIdleService.toggle()
        }

        MatusButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            size: MatusButton.Size.L
            iconName: MatusNotificationService.dndEnabled ? "do_not_disturb_on" : "do_not_disturb_off"
            text: "DND"
            active: MatusNotificationService.dndEnabled
            onClicked: MatusNotificationService.toggleDnd()
        }
    }
}

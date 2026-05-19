import "../../Services" as MatusServices
import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core

ColumnLayout {
    id: root

    property var settingsToggleFn: null

    signal closeRequested()

    width: parent.width
    spacing: Theming.spacingSm

    RowLayout {
        Layout.fillWidth: true
        spacing: Theming.spacingSm

        MatusButton {
            Layout.fillWidth: true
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
            iconName: MatusServices.MatusNightLightService.nightLightEnabled ? "bedtime" : "bedtime_off"
            text: "Night Light"
            active: MatusServices.MatusNightLightService.nightLightEnabled
            onClicked: MatusServices.MatusNightLightService.toggle()
        }

    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theming.spacingSm

        MatusButton {
            Layout.fillWidth: true
            iconName: MatusServices.MatusIdleService.idleInhibited ? "visibility" : "visibility_off"
            text: "Keep Awake"
            active: MatusServices.MatusIdleService.idleInhibited
            onClicked: MatusServices.MatusIdleService.toggle()
        }

        MatusButton {
            Layout.fillWidth: true
            iconName: MatusServices.MatusNotificationService.dndEnabled ? "do_not_disturb_on" : "do_not_disturb_off"
            text: "Do Not Disturb"
            active: MatusServices.MatusNotificationService.dndEnabled
            onClicked: MatusServices.MatusNotificationService.toggleDnd()
        }

    }

}

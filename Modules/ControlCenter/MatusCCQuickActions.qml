import "../../Services" as MatusServices
import QtQuick
import QtQuick.Layouts
import qs.Components
import qs.Core

RowLayout {
    id: root

    property var settingsToggleFn: null

    signal closeRequested()

    width: parent.width
    spacing: Theming.spacingSm

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        height: 40
        radius: Theming.radius
        color: settingsBtnMA.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh
        border.color: Theming.outlineVariant
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            spacing: Theming.spacingSm

            Text {
                text: "settings"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: 16
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: "Settings"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

        }

        MouseArea {
            id: settingsBtnMA

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.closeRequested();
                if (root.settingsToggleFn)
                    root.settingsToggleFn();

            }
        }

    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        height: 40
        radius: Theming.radius
        color: MatusServices.MatusNightLightService.nightLightEnabled ? Theming.primaryContainer : (nlBtnMA.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh)
        border.color: MatusServices.MatusNightLightService.nightLightEnabled ? Theming.primary : Theming.outlineVariant
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            spacing: Theming.spacingSm

            Text {
                text: MatusServices.MatusNightLightService.nightLightEnabled ? "nights_stay" : "light_mode"
                color: MatusServices.MatusNightLightService.nightLightEnabled ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: 16
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: "Night Light"
                color: MatusServices.MatusNightLightService.nightLightEnabled ? Theming.primaryContainerOn : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

        }

        MouseArea {
            id: nlBtnMA

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: MatusServices.MatusNightLightService.toggle()
        }

    }

}

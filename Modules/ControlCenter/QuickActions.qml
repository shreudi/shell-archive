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

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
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
            Layout.preferredHeight: 40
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
                    text: MatusServices.MatusNightLightService.nightLightEnabled ? "bedtime" : "bedtime_off"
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

    RowLayout {
        Layout.fillWidth: true
        spacing: Theming.spacingSm

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            radius: Theming.radius
            color: MatusServices.MatusIdleService.idleInhibited ? Theming.primaryContainer : (idleBtnMA.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh)
            border.color: MatusServices.MatusIdleService.idleInhibited ? Theming.primary : Theming.outlineVariant
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theming.spacingMd
                anchors.rightMargin: Theming.spacingMd
                spacing: Theming.spacingSm

                Text {
                    text: MatusServices.MatusIdleService.idleInhibited ? "visibility" : "visibility_off"
                    color: MatusServices.MatusIdleService.idleInhibited ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: 16
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "Keep Awake"
                    color: MatusServices.MatusIdleService.idleInhibited ? Theming.primaryContainerOn : Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSize
                    font.bold: true
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

            }

            MouseArea {
                id: idleBtnMA

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: MatusServices.MatusIdleService.toggle()
            }

        }

    }

}

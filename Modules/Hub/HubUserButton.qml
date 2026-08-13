pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Visual

// User identity tile for the Hub sidebar header.
// Shows avatar + username + uptime, navigates to the user-account view on click.
// Adapted from Modules/ControlCenter/UserSection.qml (avatar + uptime pattern),
// stripped of session-action buttons and adapted to sidebar navigation context.
Rectangle {
    id: root

    // --- Public API ---
    property bool active: false

    signal clicked

    Layout.fillWidth: true
    implicitHeight: Theming.rowHeightTall
    radius: Theming.radius
    color: root.active ? Theming.primaryContainer : (clickArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency))

    Behavior on color {
        ColorAnimation {
            duration: Theming.plainDurationShort3
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingMd

        // Profile picture with circular mask
        Item {
            id: avatarContainer

            width: Theming.iconCircleSize * 1.2
            height: Theming.iconCircleSize * 1.2

            // maskSource for the face MultiEffect — visible:true is required (see
            // UserSection.qml): a visible:false mask gets its FBO pruned in Qt6.
            Item {
                id: avatarMask

                anchors.fill: parent
                visible: true
                layer.enabled: true

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "white"
                }
            }

            Rectangle {
                id: avatarBg

                anchors.fill: parent
                radius: width / 2
                color: Theming.surfaceContainerHighest

                MatusIcon {
                    anchors.centerIn: parent
                    text: "person"
                    color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                    font.pixelSize: Theming.iconSizeLg
                    visible: faceImage.status !== Image.Ready
                }
            }

            Image {
                id: faceImage

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                source: MatusFaceService.faceUrl
                cache: false
                visible: status === Image.Ready
                layer.enabled: true

                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: avatarMask
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
                }
            }
        }

        // Username & uptime
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: MatusSystemService.username
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeLarge
                font.variableAxes: Theming.fontAxesDemiBold
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: "up " + MatusSystemService.uptimeString
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                elide: Text.ElideRight
            }
        }
    }

    MouseArea {
        id: clickArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

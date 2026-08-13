pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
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

        // Profile picture with circular clip
        Item {
            id: avatarContainer

            width: Theming.iconCircleSize * 1.2
            height: Theming.iconCircleSize * 1.2

            // ClippingRectangle clips the Image to a circle natively — no
            // layer/maskSource/FBO workaround. Same pattern as
            // UserAccountView.qml and LockscreenSurface.qml.
            ClippingRectangle {
                anchors.fill: parent
                radius: width / 2
                color: Theming.primaryContainer

                Image {
                    id: faceImage

                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    mipmap: true
                    sourceSize.width: width * 2
                    sourceSize.height: height * 2
                    source: MatusFaceService.faceUrl
                    cache: false
                    visible: status === Image.Ready
                }

                // account_circle fallback (end4 convention) on primaryContainer.
                // Avatar keeps its own primaryContainer identity regardless of tile
                // selection state, so fallback color is constant.
                MatusIcon {
                    anchors.centerIn: parent
                    text: "account_circle"
                    fill: 1
                    color: Theming.primaryContainerOn
                    font.pixelSize: Theming.iconSizeLg
                    visible: faceImage.status !== Image.Ready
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

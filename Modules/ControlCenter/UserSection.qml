pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Visual

Rectangle {
    id: root

    // --- Signals ---
    signal closeRequested
    signal lockRequested
    signal powerRequested

    width: parent.width
    height: Theming.rowHeightTall
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    // Main layout container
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

                    // account_circle fallback (end4 convention) on primaryContainer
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

        // Username & Uptime details
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: MatusSystemService.username
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeLarge
                font.variableAxes: Theming.fontAxesDemiBold
            }

            Text {
                Layout.fillWidth: true
                text: "up " + MatusSystemService.uptimeString
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
            }
        }

        // Session action buttons (Lock/Power)
        RowLayout {
            spacing: Theming.spacingSm

            MatusIconButton {
                iconName: "lock"
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeSm
                variant: MatusIconButton.Variant.Cookie
                onClicked: root.lockRequested()
            }

            MatusIconButton {
                iconName: "power_settings_new"
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeSm
                variant: MatusIconButton.Variant.Cookie
                onClicked: root.powerRequested()
            }
        }
    }
}

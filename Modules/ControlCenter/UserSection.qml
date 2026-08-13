pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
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

            // Profile Picture with circular mask
            Item {
                id: avatarContainer

                width: Theming.iconCircleSize * 1.2
                height: Theming.iconCircleSize * 1.2

                // maskSource for the face MultiEffect. MUST stay visible:true — in Qt6
                // a visible:false + layer.enabled item used as a MultiEffect maskSource
                // gets its FBO pruned, leaving an empty mask (face renders blank).
                // The opaque avatarBg below covers this white circle so it's never seen.
                Item {
                    id: progressMask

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
                    color: Theming.surfaceVariantOn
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
                    maskSource: progressMask
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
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

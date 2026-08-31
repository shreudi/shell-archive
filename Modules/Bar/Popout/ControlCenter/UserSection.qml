pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    // Open state of the control center popout, used to replay the profile
    // text entrance on every open.
    property bool isOpen: false

    // --- Signals ---
    signal closeRequested
    signal lockRequested
    signal powerRequested

    // --- Functions ---
    // Reset the profile texts to their pre-entrance state — the warm loader
    // keeps this popout alive between opens, so each open must restart cleanly
    function resetEntrance() {
        usernameAnim.reset();
        uptimeAnim.reset();
    }

    function startEntrance() {
        usernameAnim.start();
        uptimeAnim.start();
    }

    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    // Safety net in case construction happens while already open
    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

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

                // account profile circle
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
                id: usernameText

                Layout.fillWidth: true
                text: MatusSystemService.username
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeLarge
                // wght 800 — same maximum-bold axes as the dashboard clock digits
                font.variableAxes: ({
                        "wght": 800,
                        "wdth": 100
                    })

                PopAnim {
                    id: usernameAnim

                    target: usernameText
                    delayBase: 160
                }
            }

            Text {
                id: uptimeText

                Layout.fillWidth: true
                text: "up " + MatusSystemService.uptimeString
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall

                transform: Translate {
                    id: uptimeTranslate

                    x: Math.round(20 * Theming.fontMultiplier)
                }

                SlideAnim {
                    id: uptimeAnim

                    target: uptimeText
                    slide: uptimeTranslate
                    offset: Math.round(20 * Theming.fontMultiplier)
                    delayBase: 220
                }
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

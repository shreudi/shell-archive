pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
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
    // Reset the profile texts and session-button leap timers to their
    // pre-entrance state — the warm loader keeps this popout alive between
    // opens, so each open must restart cleanly
    function resetEntrance() {
        usernameAnim.reset();
        uptimeAnim.reset();
        lockIconRevealTimer.stop();
        powerIconRevealTimer.stop();
    }

    function startEntrance() {
        usernameAnim.start();
        uptimeAnim.start();
        lockIconRevealTimer.restart();
        powerIconRevealTimer.restart();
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
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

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
                font.weight: Theming.fontWeightDemiBold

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

            // Steady cookie shape with custom colors
            MatusIconButton {
                id: lockButton

                iconName: "lock"
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeSm
                restShape: MaterialShape.Shape.Cookie9Sided
                customBgColor: Theming.primaryContainer
                customHover: Theming.primary
                customIcon: Theming.primaryOn
                customRipple: Theming.primaryOn
                iconColor: Theming.primaryContainerOn
                onClicked: root.lockRequested()
            }

            MatusIconButton {
                id: powerButton

                iconName: "power_settings_new"
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeSm
                restShape: MaterialShape.Shape.Cookie9Sided
                customBgColor: Theming.primaryContainer
                customHover: Theming.primary
                customIcon: Theming.primaryOn
                customRipple: Theming.primaryOn
                iconColor: Theming.primaryContainerOn
                onClicked: root.powerRequested()
            }
        }
    }

    // replay timer for the lock button reveal animation
    Timer {
        id: lockIconRevealTimer

        interval: MatusMotion.scaledMs(260)
        onTriggered: lockButton.triggerLeap()
    }

    Timer {
        id: powerIconRevealTimer

        interval: MatusMotion.scaledMs(320)
        onTriggered: powerButton.triggerLeap()
    }
}

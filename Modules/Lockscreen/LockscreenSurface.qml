pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Lockscreen.Components

WlSessionLockSurface {
    id: root

    // --- Public API ---
    required property WlSessionLock lock
    required property Scope lockModule

    // --- Layout & Geometry ---
    readonly property real cardWidth: Math.round(Math.min(550, root.width * 0.4))
    readonly property real cardHeight: Math.round(Math.min(830, root.height * 0.85))
    readonly property real inputWidth: Math.round(cardWidth * 0.7)
    readonly property real subCardMargin: Math.round(16 * Theming.paddingMultiplier)
    readonly property real contentMargin: Math.round(40 * Theming.paddingMultiplier)
    readonly property real contentSpacing: Math.round(30 * Theming.spacingMultiplier)

    // --- Local State ---
    property real bgBlur: 1
    property bool anyHolding: false

    function restoreFocus() {
        if (!keyHandler.activeFocus)
            keyHandler.forceActiveFocus();
    }

    color: "transparent"
    Component.onCompleted: {
        root.restoreFocus();
    }

    // Intro animation: delay card appearance so blur background initializes first
    SequentialAnimation {
        id: initAnim

        running: true

        PauseAnimation {
            duration: MatusMotion.durationShort4
        }

        ParallelAnimation {
            NumberAnimation {
                target: background
                property: "opacity"
                to: 1
                duration: MatusMotion.durationMedium4
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultEffects
            }

            NumberAnimation {
                target: cardWrapper
                property: "opacity"
                from: 0
                to: 1
                duration: MatusMotion.durationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultEffects
            }

            NumberAnimation {
                target: cardWrapper
                property: "scale"
                from: 0.85
                to: 1
                duration: MatusMotion.durationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveFastSpatial
            }
        }
    }

    // Exit animation: unblur screencopy + fade card before WlSessionLock destroys the surface
    SequentialAnimation {
        id: unlockAnim

        running: false

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "bgBlur"
                to: 0
                duration: MatusMotion.durationMedium4
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }

            NumberAnimation {
                target: cardWrapper
                property: "opacity"
                to: 0
                duration: MatusMotion.durationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultEffects
            }

            NumberAnimation {
                target: cardWrapper
                property: "scale"
                to: 0.95
                duration: MatusMotion.durationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }
    }

    // Refocus the key handler on outside clicks.
    // hoverEnabled makes this a full-surface hover sink (gotchas §14): lock
    // UI (power button, error rows) materializes under a stationary cursor
    // after the surface maps.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.restoreFocus()
    }

    // Solid dim behind the blurred wallpaper
    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.surface, 0.95)
        opacity: background.opacity
    }

    // Blurred screencopy of the current screen
    ScreencopyView {
        id: background

        anchors.fill: parent
        captureSource: root.screen
        opacity: 0
        layer.enabled: true

        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: true
            blur: root.bgBlur
            blurMax: 64
            blurMultiplier: 1
        }
    }

    // Key handler: collects password keystrokes
    FocusScope {
        id: keyHandler

        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onPressed: function (event) {
            event.accepted = true;
            if (root.lockModule.isAuthenticating)
                return;

            if (event.key === Qt.Key_Escape) {
                root.lockModule.clearBuffer();
                return;
            }
            if (event.key === Qt.Key_Backspace) {
                root.lockModule.buffer = root.lockModule.buffer.slice(0, -1);
                return;
            }
            if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                root.lockModule.submitPassword();
                return;
            }
            if (event.text && event.text !== "" && event.text.length === 1) {
                root.lockModule.buffer += event.text;
            }
        }
    }

    // Centered card wrapper (two-container structure from SDDM LoginCard)
    Item {
        id: cardWrapper

        anchors.centerIn: parent
        width: root.cardWidth
        height: root.cardHeight
        opacity: 0
        scale: 0.85

        // Outer card
        Rectangle {
            id: mainCard

            anchors.fill: parent
            radius: Theming.radiusLockCard
            color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.lockTransparency)
            layer.enabled: true

            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Theming.withAlpha(Theming.shadow, 0.25)
                shadowVerticalOffset: 4
                shadowBlur: 0.5
            }

            // Inner card
            Rectangle {
                id: subCard

                anchors.fill: parent
                anchors.margins: root.subCardMargin
                radius: mainCard.radius - root.subCardMargin
                color: Theming.withAlpha(Theming.secondaryOn, 0.45)

                // Card content column
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: root.contentMargin
                    spacing: root.contentSpacing

                    SystemClock {
                        id: systemClock

                        precision: SystemClock.Seconds
                    }

                    // Clock
                    ColumnLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Theming.spacingSm

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: {
                                var time = Qt.formatTime(systemClock.date, "hh:mm");
                                return time.replace(":", "<span style='color:" + Theming.primary + "'>:</span>");
                            }
                            textFormat: Text.RichText
                            font.family: Theming.fontFamily
                            font.pixelSize: Math.round(Theming.fontSizeTitle * 4)
                            font.variableAxes: Theming.fontAxesDemiBold
                            color: Theming.secondary
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDate(systemClock.date, "dddd, d MMMM yyyy")
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeHuge
                            color: Theming.primary
                        }
                    }

                    // Avatar
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        width: 206
                        height: width

                        ClippingRectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.lockTransparency)

                            Image {
                                id: avatarImage

                                anchors.fill: parent
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                smooth: true
                                mipmap: true
                                sourceSize: Qt.size(412, 412)
                                cache: false
                                source: MatusFaceService.faceUrl
                            }

                            MatusIcon {
                                anchors.centerIn: parent
                                text: "person"
                                font.pixelSize: Math.round(parent.width * 0.35)
                                color: Theming.surfaceOn
                                visible: avatarImage.status !== Image.Ready
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.width / 2
                            color: "transparent"
                            border.color: Theming.primary
                            border.width: 2
                        }
                    }

                    // Username
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.lockModule.userName ? root.lockModule.userName : "User"
                        font.family: Theming.fontFamily
                        font.pixelSize: Math.round(Theming.fontSizeNormal * 1.67)
                        color: Theming.surfaceOn
                    }

                    // Password input
                    LockPasswordField {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: root.inputWidth

                        buffer: root.lockModule.buffer
                        isError: root.lockModule.isError
                        isAuthenticating: root.lockModule.isAuthenticating
                        onSubmitted: {
                            root.lockModule.submitPassword();
                            root.restoreFocus();
                        }
                    }

                    // Power buttons
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Theming.spacingLg

                        Repeater {
                            model: [
                                {
                                    "icon": "power_settings_new",
                                    "label": "poweroff",
                                    "command": ["systemctl", "poweroff"],
                                    "isError": true,
                                    "requireHold": true
                                },
                                {
                                    "icon": "restart_alt",
                                    "label": "reboot",
                                    "command": ["systemctl", "reboot"],
                                    "isError": true,
                                    "requireHold": true
                                },
                                {
                                    "icon": "bedtime",
                                    "label": "suspend",
                                    "command": ["systemctl", "suspend"],
                                    "isError": false,
                                    "requireHold": false
                                }
                            ]

                            delegate: LockPowerButton {
                                required property var modelData

                                iconText: modelData.icon
                                hoverColor: modelData.isError ? Theming.error : Theming.primary
                                requireHold: modelData.requireHold
                                onTriggered: {
                                    MatusLogger.log("Lock", "Executing " + modelData.label);
                                    if (modelData.label === "suspend")
                                        MatusIdleService.sleepRequested();

                                    Quickshell.execDetached(modelData.command);
                                }
                                onFocusRequested: root.restoreFocus()
                                onHoldStarted: root.anyHolding = true
                                onHoldCancelled: root.anyHolding = false
                            }
                        }
                    }

                    // Hold-to-confirm hint
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Theming.spacingSm
                        opacity: root.anyHolding ? 1 : Theming.opacityHint

                        MatusIcon {
                            text: "touch_app"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.pixelSize: Theming.fontSizeSmallie
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: root.anyHolding ? "Hold to confirm..." : "Hold destructive actions to confirm"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallie
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Behavior on opacity {
                            MatusAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }

                    // Bottom spacer
                    Item {
                        Layout.fillHeight: true
                    }
                }
            }
        }

        // Error toast, sibling of mainCard so it isn't clipped (from SDDM ToastMessage)
        LockToast {
            id: toast

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: -Theming.spacingMd
        }
    }

    Connections {
        function onUnlockingChanged() {
            if (root.lockModule.unlocking)
                unlockAnim.restart();
        }

        function onLockedChanged() {
            root.bgBlur = 1;
            background.opacity = root.lockModule.locked ? 1 : 0;
        }

        function onIsErrorChanged() {
            if (root.lockModule.isError) {
                toast.show();
                root.lockModule.clearBuffer();
                root.restoreFocus();
            }
        }

        function onBufferChanged() {
            if (root.lockModule.buffer !== "")
                toast.dismiss();
        }

        target: root.lockModule
    }
}

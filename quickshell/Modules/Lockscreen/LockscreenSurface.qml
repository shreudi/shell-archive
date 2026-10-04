pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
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
    readonly property real fieldWidth: Math.round(360 * Theming.paddingMultiplier)
    readonly property real topMargin: Math.round(96 * Theming.paddingMultiplier)
    readonly property real sideMargin: Math.round(72 * Theming.paddingMultiplier)
    readonly property real bottomMargin: Math.round(56 * Theming.paddingMultiplier)
    readonly property real edgeMargin: Math.round(48 * Theming.paddingMultiplier)

    // --- Local State ---
    property real bgBlur: 1
    property bool anyHolding: false
    readonly property var player: MatusMprisService.activePlayer
    readonly property bool hasPlayer: root.player !== null && !MatusMprisService.isIdle(root.player)

    function restoreFocus() {
        if (!keyHandler.activeFocus)
            keyHandler.forceActiveFocus();
    }

    color: "transparent"
    Component.onCompleted: {
        root.restoreFocus();
    }

    // Intro animation: delay content appearance so blur background initializes first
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
                target: content
                property: "opacity"
                from: 0
                to: 1
                duration: MatusMotion.durationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultEffects
            }

            NumberAnimation {
                target: contentSlide
                property: "y"
                from: Math.round(24 * Theming.paddingMultiplier)
                to: 0
                duration: MatusMotion.durationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveFastSpatial
            }
        }
    }

    // Exit animation: fade content fast so the compositor reveals the real desktop immediately
    SequentialAnimation {
        id: unlockAnim

        running: false

        ParallelAnimation {
            NumberAnimation {
                target: content
                property: "opacity"
                to: 0
                duration: MatusMotion.durationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultEffects
            }
        }
    }

    // Refocus the key handler on outside clicks.
    // hoverEnabled makes this a full-surface hover sink (gotchas §14)
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.restoreFocus()
    }

    // Opaque base so an unset wallpaper still reads as a solid surface
    Rectangle {
        anchors.fill: parent
        color: Theming.surface
        opacity: background.opacity
    }

    // Light scrim so the desktop shows through the blur instead of hiding behind it
    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.surface, 0.35)
        opacity: background.opacity
    }

    // Current wallpaper, held slightly zoomed while locked
    Image {
        id: background

        anchors.fill: parent
        source: MatusWallpaperService.enabled && MatusWallpaperService.currentPath !== "" ? "file://" + MatusWallpaperService.cleanPath(MatusWallpaperService.currentPath) : ""
        visible: source != ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: Qt.size(Math.round(width), Math.round(height))
        opacity: 0
        scale: 1.06
        layer.enabled: root.lockModule.locked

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
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
                return;
            if (event.key === Qt.Key_Backspace) {
                if (root.lockModule.isError)
                    root.lockModule.isError = false;
                root.lockModule.buffer = root.lockModule.buffer.slice(0, -1);
                return;
            }
            if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                root.lockModule.submitPassword();
                return;
            }
            if (event.text && event.text !== "" && event.text.length === 1) {
                if (event.text.charCodeAt(0) < 32)
                    return;
                if (root.lockModule.isError)
                    root.lockModule.isError = false;
                root.lockModule.buffer += event.text;
            }
        }
    }

    // Transparent content layer: clock + now playing top-left, notifs top-right, auth bottom-center, tools bottom-left, power bottom-right
    Item {
        id: content

        anchors.fill: parent
        opacity: 0

        transform: Translate {
            id: contentSlide
        }

        // Top-left: Decoupled digital clock with live date/weather and now-playing track cluster
        ColumnLayout {
            id: clockSection

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.leftMargin: root.sideMargin
            anchors.topMargin: root.topMargin
            spacing: Math.round(24 * Theming.spacingMultiplier)

            LockClock {
                id: lockClock
            }

            LockNowPlaying {
                visible: root.hasPlayer
                title: root.hasPlayer ? (root.player.trackTitle || "") : ""
                artist: root.hasPlayer ? (root.player.trackArtist || root.player.identity || "") : ""
                artUrl: root.hasPlayer ? root.player.trackArtUrl : ""
            }
        }

        // Top-right: Translucent glass notifications card aligned with top of the clock section
        LockNotificationsCard {
            anchors.right: parent.right
            anchors.top: clockSection.top
            // move abit down to allign with clock
            anchors.topMargin: Math.round(26 * Theming.paddingMultiplier)
            anchors.rightMargin: root.sideMargin
        }

        // Bottom-center: User profile avatar, username, password field, and confirmation hint
        ColumnLayout {
            id: authColumn

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.bottomMargin
            spacing: Math.round(14 * Theming.spacingMultiplier)

            // User profile avatar
            MatusMaskedImage {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: Math.round(76 * Theming.paddingMultiplier)
                implicitHeight: Math.round(76 * Theming.paddingMultiplier)
                radius: width / 2
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.5)
                source: MatusFaceService.faceUrl
                fallbackIcon: "person"
                fallbackIconColor: Theming.surfaceOn
                fallbackIconSize: Math.round(38 * Theming.fontMultiplier)
                fallbackIconFill: 1
            }

            // Username
            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: MatusSystemService.username || (root.lockModule.userName ? root.lockModule.userName : "User")
                size: Math.round(Theming.fontSizeLarge * 1.25)
                weight: MatusText.Weight.DemiBold
                color: Theming.surfaceOn
            }

            // Password entry field
            LockPasswordField {
                id: passwordField

                Layout.alignment: Qt.AlignHCenter
                maxWidth: root.fieldWidth

                buffer: root.lockModule.buffer
                isError: root.lockModule.isError
                isAuthenticating: root.lockModule.isAuthenticating
                onSubmitted: {
                    root.lockModule.submitPassword();
                    root.restoreFocus();
                }
                onFocusRequested: root.restoreFocus()
            }

            // Destructive action / auth hint
            RowLayout {
                id: hintRow

                Layout.alignment: Qt.AlignHCenter
                spacing: Theming.spacingSm
                opacity: root.anyHolding ? 1 : Theming.opacityHint

                MatusIcon {
                    text: "touch_app"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.pixelSize: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                MatusText {
                    text: root.anyHolding ? "Hold to confirm..." : "Hold destructive actions to confirm"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    size: Theming.fontSizeSmallie
                    Layout.alignment: Qt.AlignVCenter
                }

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Bottom-left: Expanding quick lock utilities (DND, Night Light, Keep Awake, Audio Mute)
        LockQuickTools {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: root.sideMargin
            anchors.bottomMargin: root.bottomMargin
            onFocusRequested: root.restoreFocus()
        }

        // Bottom-right: Expanding floating power action menu (Poweroff, Reboot, Suspend)
        LockPowerMenu {
            id: powerMenu

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: root.sideMargin
            anchors.bottomMargin: root.bottomMargin
            onFocusRequested: root.restoreFocus()
            onAnyHoldingChanged: root.anyHolding = powerMenu.anyHolding
        }
    }

    // Error toast floating top-center, above everything
    LockToast {
        id: toast

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: root.edgeMargin
        z: 1
    }

    Connections {
        function onUnlockingChanged() {
            if (root.lockModule.unlocking)
                unlockAnim.restart();
        }

        function onLockedChanged() {
            if (root.lockModule.locked) {
                root.bgBlur = 1;
                background.scale = 1.06;
            }
            background.opacity = root.lockModule.locked ? 1 : 0;
        }

        function onIsErrorChanged() {
            if (root.lockModule.isError) {
                toast.show();
                root.lockModule.buffer = "";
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

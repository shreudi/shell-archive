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
import qs.Modules.Background.BackgroundWidgets.Clock

WlSessionLockSurface {
    id: root

    // --- Public API ---
    required property WlSessionLock lock
    required property Scope lockModule

    // --- Layout & Geometry ---
    readonly property real fieldWidth: Math.round(380 * Theming.paddingMultiplier)
    readonly property real edgeMargin: Math.round(48 * Theming.paddingMultiplier)
    readonly property real bottomMargin: Math.round(64 * Theming.paddingMultiplier)
    readonly property real contentSpacing: Math.round(24 * Theming.spacingMultiplier)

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

    // Exit animation: fade content fast so the compositor reveals the real
    // desktop immediately. Deliberately no unzoom/unblur choreography: the
    // background is wallpaper-only (not a frozen desktop), so lingering on it
    // would flash windowless wallpaper instead of returning to the session.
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
    // hoverEnabled makes this a full-surface hover sink (gotchas §14): lock
    // UI (power buttons, error rows) materializes under a stationary cursor
    // after the surface maps.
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

    // Current wallpaper, held slightly zoomed while locked — always the
    // desktop, never window contents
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

    // Transparent content layer: clock + now playing top-left, auth bottom-center
    Item {
        id: content

        anchors.fill: parent
        opacity: 0

        transform: Translate {
            id: contentSlide
        }

        // Clock and now-playing cluster floating middle-left over the blur
        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: root.edgeMargin + Math.round(64 * Theming.paddingMultiplier)
            anchors.verticalCenterOffset: Math.round(-40 * Theming.paddingMultiplier)
            spacing: Math.round(32 * Theming.spacingMultiplier)

            StackedClock {
                id: lockClock

                anchors.verticalCenter: parent.verticalCenter
            }

            LockNowPlaying {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.hasPlayer
                title: root.hasPlayer ? (root.player.trackTitle || "") : ""
                artist: root.hasPlayer ? (root.player.trackArtist || root.player.identity || "") : ""
                artUrl: root.hasPlayer ? root.player.trackArtUrl : ""
            }
        }

        // Weather and notification summary stacked mid-right, aligned with
        // the left cluster
        Column {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: root.edgeMargin + Math.round(64 * Theming.paddingMultiplier)
            anchors.verticalCenterOffset: Math.round(-40 * Theming.paddingMultiplier)
            spacing: Math.round(16 * Theming.spacingMultiplier)

            LockWeatherRow {
                anchors.right: parent.right
                visible: MatusWeatherService.temperature !== ""
                temp: MatusWeatherService.temperature
                condition: MatusWeatherService.description
                icon: MatusWeatherService.iconName
            }

            LockNotificationsCard {
                anchors.right: parent.right
                visible: MatusNotificationService.historyList.length > 0
                items: MatusNotificationService.historyList.slice(0, 3)
                totalCount: MatusNotificationService.notificationCount
            }
        }

        // Username and glass password field centered near the bottom
        Column {
            id: authColumn

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.bottomMargin
            spacing: Math.round(12 * Theming.spacingMultiplier)

            MatusText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.lockModule.userName ? root.lockModule.userName : "User"
                size: Math.round(Theming.fontSizeNormal * 1.67)
                color: Theming.surfaceOn
            }

            LockPasswordField {
                id: passwordField

                anchors.horizontalCenter: parent.horizontalCenter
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

            // Hold-to-confirm hint for the power buttons
            Row {
                id: hintRow

                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theming.spacingSm
                opacity: root.anyHolding ? 1 : Theming.opacityHint

                MatusIcon {
                    text: "touch_app"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.pixelSize: Theming.fontSizeSmallie
                    anchors.verticalCenter: parent.verticalCenter
                }

                MatusText {
                    text: root.anyHolding ? "Hold to confirm..." : "Hold destructive actions to confirm"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    size: Theming.fontSizeSmallie
                    anchors.verticalCenter: parent.verticalCenter
                }

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Power buttons bottom-right, center axis computed to match the
        // password field (56 is the LockPowerButton circle size)
        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: root.edgeMargin + Math.round(64 * Theming.paddingMultiplier)
            anchors.bottomMargin: root.bottomMargin + hintRow.height + Math.round(12 * Theming.spacingMultiplier) + Math.round((passwordField.height - 56) / 2)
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

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Dynamic lock pill at the top of the lockscreen: displays lock status and
// morphs into an expressive error toast with shake animation on incorrect password.
Item {
    id: root

    // --- Public API ---
    property bool isError: MatusLockService.isError
    property bool isAuthenticating: MatusLockService.isAuthenticating
    property bool isUnlocking: MatusLockService.unlocking
    property bool isCapsLock: MatusLockService.capsLock
    property string errorMessage: "Incorrect password"

    // --- Functions ---
    function show(msg) {
        if (msg)
            root.errorMessage = msg
        shakeAnim.restart()
    }

    function dismiss() {
        MatusLockService.isError = false
    }

    onIsErrorChanged: {
        if (root.isError)
            root.show()
    }

    // --- Layout & Geometry ---
    implicitHeight: Math.round(40 * Theming.paddingMultiplier)
    implicitWidth: {
        if (root.isError)
            return errorRow.implicitWidth + Math.round(28 * Theming.paddingMultiplier)
        if (root.isAuthenticating)
            return authRow.implicitWidth + Math.round(28 * Theming.paddingMultiplier)
        if (root.isUnlocking)
            return unlockRow.implicitWidth + Math.round(28 * Theming.paddingMultiplier)
        if (root.isCapsLock)
            return capsRow.implicitWidth + Math.round(28 * Theming.paddingMultiplier)
        return normalRow.implicitWidth + Math.round(24 * Theming.paddingMultiplier)
    }
    width: implicitWidth
    height: implicitHeight

    transform: Translate {
        id: shakeTransform
    }

    Behavior on implicitWidth {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    // Frosted glass background with MultiEffect shadow (RectangularShadow fills behind translucent glass and darkens it)
    Rectangle {
        id: bgRect

        readonly property real baseAlpha: (MatusConfig.configLoaded ? MatusConfig.lockscreen.elementTransparency : 88) / 100

        anchors.fill: parent
        radius: height / 2
        color: {
            if (root.isError)
                return Theming.withAlpha(Theming.errorContainer, 0.92)
            if (root.isUnlocking)
                return Theming.withAlpha(Theming.primaryContainer, 0.92)
            return Theming.withAlpha(Theming.surfaceContainerHigh, bgRect.baseAlpha)
        }

        layer.enabled: root.visible && MatusConfig.appearance.shadowsEnabled
        layer.smooth: true
        layer.effect: MultiEffect {
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    // --- Animations ---
    SequentialAnimation {
        id: shakeAnim

        running: false

        NumberAnimation {
            target: shakeTransform
            property: "x"
            to: -6
            duration: MatusMotion.durationShort1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        NumberAnimation {
            target: shakeTransform
            property: "x"
            to: 6
            duration: MatusMotion.durationShort1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        NumberAnimation {
            target: shakeTransform
            property: "x"
            to: -4
            duration: MatusMotion.durationShort1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        NumberAnimation {
            target: shakeTransform
            property: "x"
            to: 4
            duration: MatusMotion.durationShort1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }

        NumberAnimation {
            target: shakeTransform
            property: "x"
            to: 0
            duration: MatusMotion.durationShort1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastSpatial
        }
    }

    // Normal Locked State
    RowLayout {
        id: normalRow

        anchors.centerIn: parent
        spacing: Theming.spacingSm
        opacity: (!root.isError && !root.isAuthenticating && !root.isUnlocking && !root.isCapsLock) ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            font.pixelSize: Math.round(18 * Theming.fontMultiplier)
            text: "lock"
            fill: 1
            color: Theming.surfaceOn
            Layout.alignment: Qt.AlignVCenter
        }

        MatusText {
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.Medium
            text: "Locked"
            color: Theming.surfaceOn
            Layout.alignment: Qt.AlignVCenter
        }
    }

    // Caps Lock Active State
    RowLayout {
        id: capsRow

        anchors.centerIn: parent
        spacing: Theming.spacingSm
        opacity: (root.isCapsLock && !root.isError && !root.isAuthenticating && !root.isUnlocking) ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            font.pixelSize: Math.round(18 * Theming.fontMultiplier)
            text: "keyboard_capslock"
            fill: 1
            color: Theming.surfaceOn
            Layout.alignment: Qt.AlignVCenter
        }

        MatusText {
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.Medium
            text: "Caps Lock ON"
            color: Theming.surfaceOn
            Layout.alignment: Qt.AlignVCenter
        }
    }

    // Authenticating State
    RowLayout {
        id: authRow

        anchors.centerIn: parent
        spacing: Theming.spacingSm
        opacity: (root.isAuthenticating && !root.isError) ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusSpinner {
            font.pixelSize: Math.round(16 * Theming.fontMultiplier)
            color: Theming.primary
            Layout.alignment: Qt.AlignVCenter
        }

        MatusText {
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.Medium
            text: "Authenticating..."
            color: Theming.surfaceOn
            Layout.alignment: Qt.AlignVCenter
        }
    }

    // Unlocking State
    RowLayout {
        id: unlockRow

        anchors.centerIn: parent
        spacing: Theming.spacingSm
        opacity: (root.isUnlocking && !root.isError) ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            font.pixelSize: Math.round(18 * Theming.fontMultiplier)
            text: "lock_open"
            fill: 1
            color: Theming.primaryContainerOn
            Layout.alignment: Qt.AlignVCenter
        }

        MatusText {
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.Medium
            text: "Unlocked"
            color: Theming.primaryContainerOn
            Layout.alignment: Qt.AlignVCenter
        }
    }

    // Error / Wrong Password State
    RowLayout {
        id: errorRow

        anchors.centerIn: parent
        spacing: Theming.spacingSm
        opacity: root.isError ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            font.pixelSize: Math.round(18 * Theming.fontMultiplier)
            text: "error"
            fill: 1
            color: Theming.errorContainerOn
            Layout.alignment: Qt.AlignVCenter
        }

        MatusText {
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.Medium
            text: root.errorMessage
            color: Theming.errorContainerOn
            Layout.alignment: Qt.AlignVCenter
        }
    }
}

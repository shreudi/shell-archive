import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtCore
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Modules.Lockscreen.Components

WlSessionLockSurface {
    // --- Background: ScreencopyView + blur ---
    // --- Key handler ---
    // --- Centered card (two-container structure from SDDM LoginCard) ---
    // --- Show toast on auth error ---
    // --- Animate background opacity on lock state change ---

    id: root

    required property WlSessionLock lock
    required property Scope lockModule
    readonly property var _avatarCandidates: {
        var list = [];
        var home = StandardPaths.writableLocation(StandardPaths.HomeLocation).toString();
        if (home && home !== "") {
            var path = home.startsWith("file://") ? home.substring(7) : home;
            list.push(path + "/.face.icon");
            list.push(path + "/.face");
        }
        return list;
    }
    property int _avatarIndex: 0
    readonly property url _avatarSource: _avatarCandidates.length > 0 ? _avatarCandidates[_avatarIndex] : ""
    readonly property real cardWidth: Math.round(Math.min(550, root.width * 0.4))
    readonly property real cardHeight: Math.round(Math.min(830, root.height * 0.85))
    readonly property real inputWidth: Math.round(cardWidth * 0.7)
    readonly property real _subCardMargin: Math.round(16 * Theming.paddingMultiplier)
    readonly property real _contentMargin: Math.round(40 * Theming.paddingMultiplier)
    readonly property real _contentSpacing: Math.round(30 * Theming.spacingMultiplier)
    property real _bgBlur: 1
    property bool _anyHolding: false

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
            duration: Theming.plainDurationShort4
        }

        ParallelAnimation {
            NumberAnimation {
                target: background
                property: "opacity"
                to: 1
                duration: Theming.plainDurationMedium4
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveDefaultEffects
            }

            NumberAnimation {
                target: cardWrapper
                property: "opacity"
                from: 0
                to: 1
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveDefaultEffects
            }

            NumberAnimation {
                target: cardWrapper
                property: "scale"
                from: 0.85
                to: 1
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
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
                property: "_bgBlur"
                to: 0
                duration: Theming.plainDurationMedium4
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.plainEasingStandardDecel
            }

            NumberAnimation {
                target: cardWrapper
                property: "opacity"
                to: 0
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveDefaultEffects
            }

            NumberAnimation {
                target: cardWrapper
                property: "scale"
                to: 0.95
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveDefaultSpatial
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.restoreFocus()
    }

    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.surface, 0.95)
        opacity: background.opacity
    }

    ScreencopyView {
        id: background

        anchors.fill: parent
        captureSource: root.screen
        opacity: 0
        layer.enabled: true

        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: true
            blur: root._bgBlur
            blurMax: 64
            blurMultiplier: 1
        }
    }

    FocusScope {
        id: keyHandler

        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onPressed: function(event) {
            event.accepted = true;
            if (root.lockModule.isAuthenticating)
                return ;

            if (event.key === Qt.Key_Escape) {
                root.lockModule.clearBuffer();
                return ;
            }
            if (event.key === Qt.Key_Backspace) {
                toast.dismiss();
                root.lockModule.buffer = root.lockModule.buffer.slice(0, -1);
                return ;
            }
            if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                root.lockModule.submitPassword();
                return ;
            }
            if (event.text && event.text !== "" && event.text.length === 1) {
                toast.dismiss();
                root.lockModule.buffer += event.text;
            }
        }
    }

    Item {
        // --- Toast (from SDDM ToastMessage, sibling of mainCard so not clipped) ---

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
            // 75px at default scale — matches the original SDDM LoginCard cardRadius.
            // Scales with the Appearance > Corner roundness setting.
            radius: Theming.radiusLockCard
            color: Theming.withAlpha(Theming.surface, MatusConfig.lockTransparency)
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
                anchors.margins: root._subCardMargin
                radius: mainCard.radius - root._subCardMargin
                color: Theming.withAlpha(Theming.secondaryOn, 0.45)

                ColumnLayout {
                    // --- Clock ---
                    // --- Avatar ---
                    // --- Username ---
                    // --- Password input (from SDDM PasswordInput) ---
                    // --- Power buttons (from SDDM PowerButton) ---

                    anchors.fill: parent
                    anchors.margins: root._contentMargin
                    spacing: root._contentSpacing

                    SystemClock {
                        id: systemClock

                        precision: SystemClock.Seconds
                    }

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
                            font.weight: Theming.fontWeightDemiBold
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

                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        width: 206
                        height: width

                        ClippingRectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: Theming.withAlpha(Theming.surface, MatusConfig.lockTransparency)

                            Image {
                                id: avatarImage

                                anchors.fill: parent
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                smooth: true
                                mipmap: true
                                source: root._avatarSource
                                onStatusChanged: {
                                    if (status === Image.Error && root._avatarIndex < root._avatarCandidates.length - 1)
                                        root._avatarIndex += 1;
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "person"
                                font.family: Theming.fontFamilyIcon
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

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.lockModule.userName ? root.lockModule.userName : "User"
                        font.family: Theming.fontFamily
                        font.pixelSize: Math.round(Theming.fontSizeNormal * 1.67)
                        color: Theming.surfaceOn
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: root.inputWidth
                        Layout.preferredHeight: Math.round(Theming.rowHeight * 1.15)
                        color: Theming.withAlpha(Theming.surface, 0.5)
                        // Mimics the original SDDM PasswordInput: radius = elementRadius (25) clamped to height/2.
                        // Theming.radius * 2 approximates elementRadius; Math.min prevents overflow.
                        // Scales with the Appearance > Corner roundness setting.
                        radius: Math.min(Theming.radius * 2, Math.min(width, height) / 2)
                        border.color: {
                            if (root.lockModule.isError)
                                return Theming.error;

                            if (root.lockModule.isAuthenticating)
                                return Theming.primary;

                            if (root.lockModule.buffer !== "")
                                return Theming.primary;

                            return Theming.outline;
                        }
                        border.width: 2

                        // Lock icon
                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Theming.spacingMd
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Theming.iconSize
                            text: "\ue897"
                            color: Theming.surfaceVariantOn
                        }

                        // Password area
                        Rectangle {
                            anchors.centerIn: parent
                            color: "transparent"
                            width: parent.width * 0.55
                            height: parent.height
                            clip: true

                            transform: Translate {
                                id: shakeTransform

                                x: 0
                            }

                            Text {
                                anchors.centerIn: parent
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                text: "Enter your password"
                                color: Theming.surfaceVariantOn
                                opacity: root.lockModule.buffer === "" ? 1 : 0

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Theming.plainDurationShort4
                                    }
                                }
                            }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: Theming.spacingSm

                                Repeater {
                                    model: root.lockModule.buffer.length

                                    Rectangle {
                                        radius: Math.min(Theming.radiusHandle, width / 2)
                                        width: 12
                                        height: 12
                                        color: Theming.surfaceOn
                                    }
                                }

                                // Blinking cursor
                                Rectangle {
                                    property bool blink: true

                                    visible: root.lockModule.buffer !== ""
                                    width: 2
                                    height: 25
                                    color: Theming.surfaceOn
                                    opacity: blink ? 1 : 0

                                    Timer {
                                        running: parent.visible
                                        repeat: true
                                        interval: 530
                                        onTriggered: parent.blink = !parent.blink
                                    }

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Theming.plainDurationShort4
                                        }
                                    }
                                }
                            }
                        }

                        // Submit button — same pattern as the password input row above.
                        // The 35×35 size means height/2 (17.5) always caps the radius, so it renders
                        // as a circle. Scales with the Appearance > Corner roundness setting.
                        Rectangle {
                            radius: Math.min(Theming.radius * 2, Math.min(width, height) / 2)
                            width: 35
                            height: 35
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.rightMargin: 8
                            color: root.lockModule.buffer === "" ? Theming.surfaceVariant : Theming.primary

                            Text {
                                anchors.centerIn: parent
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSize
                                text: "\ue5c8"
                                color: root.lockModule.buffer === "" ? Theming.surfaceOn : Theming.primaryOn

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theming.plainDurationShort4
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.lockModule.submitPassword();
                                    root.restoreFocus();
                                }
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theming.plainDurationShort4
                                }
                            }
                        }

                        // Shake on error
                        SequentialAnimation {
                            id: shakeAnim

                            running: root.lockModule.isError
                            loops: 1

                            NumberAnimation {
                                target: shakeTransform
                                property: "x"
                                to: -8
                                duration: 50
                            }

                            NumberAnimation {
                                target: shakeTransform
                                property: "x"
                                to: 8
                                duration: 50
                            }

                            NumberAnimation {
                                target: shakeTransform
                                property: "x"
                                to: -6
                                duration: 50
                            }

                            NumberAnimation {
                                target: shakeTransform
                                property: "x"
                                to: 6
                                duration: 50
                            }

                            NumberAnimation {
                                target: shakeTransform
                                property: "x"
                                to: 0
                                duration: 50
                            }
                        }

                        Behavior on border.color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort4
                            }
                        }

                        // Pulse border while authenticating
                        SequentialAnimation on border.color {
                            id: authPulseAnim

                            running: root.lockModule.isAuthenticating && !root.lockModule.isError
                            loops: Animation.Infinite

                            ColorAnimation {
                                to: Theming.primary
                                duration: 250
                                easing.type: Easing.InSine
                            }

                            ColorAnimation {
                                to: Qt.lighter(Theming.primary, 1.3)
                                duration: 400
                                easing.type: Easing.InOutSine
                            }

                            ColorAnimation {
                                to: Qt.darker(Theming.primary, 1.4)
                                duration: 500
                                easing.type: Easing.InOutSine
                            }

                            PauseAnimation {
                                duration: 500
                            }
                        }
                    }

                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Theming.spacingLg

                        Repeater {
                            model: [
                                {
                                    icon: "\ue8ac",
                                    label: "poweroff",
                                    command: ["systemctl", "poweroff"],
                                    isError: true,
                                    requireHold: true
                                },
                                {
                                    icon: "\uf053",
                                    label: "reboot",
                                    command: ["systemctl", "reboot"],
                                    isError: true,
                                    requireHold: true
                                },
                                {
                                    icon: "bedtime",
                                    label: "suspend",
                                    command: ["systemctl", "suspend"],
                                    isError: false,
                                    requireHold: false
                                }
                            ]

                            delegate: LockPowerButton {
                                required property var modelData

                                iconText: modelData.icon
                                hoverColor: modelData.isError ? Theming.error : Theming.primary
                                requireHold: modelData.requireHold
                                onClickedAction: function() {
                                    MatusLogger.log("Lock", "Executing " + modelData.label);
                                    Quickshell.execDetached(modelData.command);
                                }
                                onRestoreFocus: root.restoreFocus
                                onHoldStarted: root._anyHolding = true
                                onHoldCancelled: root._anyHolding = false
                            }
                        }
                    }

                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Theming.spacingSm
                        opacity: root._anyHolding ? 1 : Theming.opacityHint

                        Text {
                            text: "touch_app"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Theming.fontSizeSmallie
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: root._anyHolding ? "Hold to confirm..." : "Hold destructive actions to confirm"
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallie
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theming.plainDurationShort3
                            }
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }
            }
        }

        LockToast {
            id: toast

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: -Theming.spacingMd
            onDismissed: root.lockModule.clearBuffer()
        }
    }

    Connections {
        function onUnlockingChanged() {
            if (root.lockModule.unlocking)
                unlockAnim.restart();
        }

        function onLockedChanged() {
            root._bgBlur = 1;
            background.opacity = root.lockModule.locked ? 1 : 0;
        }

        function onIsErrorChanged() {
            if (root.lockModule.isError) {
                toast.show();
                root.lockModule.clearBuffer();
                root.restoreFocus();
            }
        }

        target: root.lockModule
    }
}

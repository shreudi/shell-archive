import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtCore
import Quickshell
import Quickshell.Wayland
import qs.Core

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
        var home = StandardPaths.writableLocation(StandardPaths.HomeLocation);
        if (home && home !== "") {
            var path = home.startsWith("file://") ? home : "file://" + home;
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
    readonly property real _cardRadius: Theming.radiusLg
    readonly property real _subCardMargin: Math.round(16 * Theming.paddingMultiplier)
    readonly property real _contentMargin: Math.round(40 * Theming.paddingMultiplier)
    readonly property real _contentSpacing: Math.round(30 * Theming.spacingMultiplier)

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
                target: cardWrapper
                property: "opacity"
                from: 0
                to: 1
                duration: Theming.plainDurationMedium1
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }

            NumberAnimation {
                target: cardWrapper
                property: "scale"
                from: 0.85
                to: 1
                duration: Theming.plainDurationMedium1
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }

        }

    }

    ScreencopyView {
        id: background

        anchors.fill: parent
        captureSource: root.screen
        opacity: 0

        Connections {
            function onLockedChanged() {
                if (root.lockModule.locked)
                    background.captureFrame();

            }

            target: root.lockModule
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.plainDurationMedium4
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveDefaultEffects
            }

        }

    }

    MultiEffect {
        anchors.fill: background
        source: background
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 64
        opacity: background.opacity

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.plainDurationMedium4
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveDefaultEffects
            }

        }

    }

    // Dim overlay on top of blurred background for readability
    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.scrim, Theming.opacityScrimHeavy)
        opacity: cardWrapper.opacity
    }

    Item {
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
                toast.clear();
                root.lockModule.buffer = root.lockModule.buffer.slice(0, -1);
                return ;
            }
            if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                root.lockModule.submitPassword();
                return ;
            }
            if (event.text && event.text !== "" && event.text.length === 1) {
                toast.clear();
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
            radius: root._cardRadius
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
                            font.pixelSize: Math.round(Theming.fontSizeXxl * 4)
                            font.bold: true
                            color: Theming.secondary
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDate(systemClock.date, "dddd, d MMMM yyyy")
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeLg
                            color: Theming.primary
                        }

                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: Math.round(Theming.iconCircleSize * 3.5)
                        height: width
                        radius: width / 2
                        color: Theming.withAlpha(Theming.surface, MatusConfig.lockTransparency)
                        clip: true

                        Image {
                            id: avatarImage

                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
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
                            font.pixelSize: Theming.iconSizeXl * 2
                            color: Theming.surfaceOn
                            visible: avatarImage.status !== Image.Ready
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: "transparent"
                            border.color: Theming.primary
                            border.width: 2
                        }

                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.lockModule.userName ? root.lockModule.userName : "User"
                        font.family: Theming.fontFamily
                        font.pixelSize: Math.round(Theming.fontSize * 1.67)
                        color: Theming.surfaceOn
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: root.inputWidth
                        Layout.preferredHeight: Math.round(Theming.rowHeight * 1.15)
                        color: Theming.withAlpha(Theming.surface, 0.5)
                        radius: Math.min(Theming.radius, Math.min(width, height) / 2)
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
                        transform: Translate {
                            id: shakeTransform

                            x: 0
                        }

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

                            Text {
                                anchors.centerIn: parent
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSize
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

                        // Submit button
                        Rectangle {
                            radius: Math.min(Theming.radius, Math.min(width, height) / 2)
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

                        // Power off
                        Rectangle {
                            width: 70
                            height: 70
                            radius: width / 2
                            color: Theming.withAlpha(Theming.surface, 0.2)
                            border.color: powerOffMouse.containsMouse ? Theming.withAlpha(Theming.error, 0.7) : Theming.withAlpha(Theming.outline, 0.4)
                            border.width: 2

                            Text {
                                anchors.centerIn: parent
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSizeLg
                                text: "\ue8ac"
                                color: powerOffMouse.containsMouse ? Theming.error : Theming.surfaceOn

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theming.plainDurationShort4
                                    }

                                }

                            }

                            MouseArea {
                                id: powerOffMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["systemctl", "poweroff"]);
                                    root.restoreFocus();
                                }
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theming.plainDurationShort4
                                }

                            }

                            Behavior on border.color {
                                ColorAnimation {
                                    duration: Theming.plainDurationShort4
                                }

                            }

                        }

                        // Reboot
                        Rectangle {
                            width: 70
                            height: 70
                            radius: width / 2
                            color: Theming.withAlpha(Theming.surface, 0.2)
                            border.color: rebootMouse.containsMouse ? Theming.withAlpha(Theming.primary, 0.7) : Theming.withAlpha(Theming.outline, 0.4)
                            border.width: 2

                            Text {
                                anchors.centerIn: parent
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSizeLg
                                text: "\uf053"
                                color: rebootMouse.containsMouse ? Theming.primary : Theming.surfaceOn

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theming.plainDurationShort4
                                    }

                                }

                            }

                            MouseArea {
                                id: rebootMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["systemctl", "reboot"]);
                                    root.restoreFocus();
                                }
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theming.plainDurationShort4
                                }

                            }

                            Behavior on border.color {
                                ColorAnimation {
                                    duration: Theming.plainDurationShort4
                                }

                            }

                        }

                        // Suspend
                        Rectangle {
                            width: 70
                            height: 70
                            radius: width / 2
                            color: Theming.withAlpha(Theming.surface, 0.2)
                            border.color: suspendMouse.containsMouse ? Theming.withAlpha(Theming.primary, 0.7) : Theming.withAlpha(Theming.outline, 0.4)
                            border.width: 2

                            Text {
                                anchors.centerIn: parent
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSizeLg
                                text: "bedtime"
                                color: suspendMouse.containsMouse ? Theming.primary : Theming.surfaceOn

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theming.plainDurationShort4
                                    }

                                }

                            }

                            MouseArea {
                                id: suspendMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["systemctl", "suspend"]);
                                    root.restoreFocus();
                                }
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theming.plainDurationShort4
                                }

                            }

                            Behavior on border.color {
                                ColorAnimation {
                                    duration: Theming.plainDurationShort4
                                }

                            }

                        }

                    }

                    Item {
                        Layout.fillHeight: true
                    }

                }

            }

        }

        Rectangle {
            id: toast

            property string message: ""
            property bool isOpen: false

            function show(msg) {
                toast.message = msg;
                toast.isOpen = true;
                dismissTimer.restart();
            }

            function clear() {
                toast.isOpen = false;
                toast.message = "";
            }

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: -Theming.spacingMd
            width: toastContent.implicitWidth + 48
            height: toastContent.implicitHeight + 24
            color: Theming.withAlpha(Theming.error, 0.95)
            radius: Math.min(Theming.radius, Math.min(width, height) / 2)
            opacity: isOpen ? 1 : 0
            scale: isOpen ? 1 : 0.6
            visible: opacity > 0

            RowLayout {
                id: toastContent

                anchors.centerIn: parent
                spacing: Theming.spacing

                Text {
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Math.round(Theming.iconSize * 1.1)
                    text: "\ue000"
                    color: Theming.errorOn
                }

                Text {
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(Theming.fontSize * 1.1)
                    text: toast.message
                    color: Theming.errorOn
                }

            }

            Timer {
                id: dismissTimer

                interval: 3000
                onTriggered: toast.isOpen = false
            }

            Connections {
                function onIsOpenChanged() {
                    if (!toast.isOpen)
                        toast.message = "";

                }

                target: toast
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theming.plainDurationMedium1
                    easing.type: isOpen ? Easing.OutCubic : Easing.InCubic
                }

            }

            Behavior on scale {
                NumberAnimation {
                    duration: Theming.plainDurationMedium1
                    easing.type: isOpen ? Easing.OutCubic : Easing.InBack
                }

            }

        }

    }

    Connections {
        function onIsErrorChanged() {
            if (root.lockModule.isError) {
                toast.show(root.lockModule.errorMessage);
                root.lockModule.clearBuffer();
                root.restoreFocus();
            }
        }

        target: root.lockModule
    }

    Connections {
        function onLockedChanged() {
            background.opacity = root.lockModule.locked ? 1 : 0;
        }

        target: root.lockModule
    }

}

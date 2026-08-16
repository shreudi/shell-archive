pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Password entry field with dots, blinking cursor, submit button, error shake and
// auth-pulse border (from SDDM PasswordInput). Pixel sizes are deliberately unscaled
// to keep the lockscreen look consistent.
Rectangle {
    id: root

    // --- Public API ---
    property string buffer: ""
    property bool isError: false
    property bool isAuthenticating: false

    signal submitted

    implicitHeight: Math.round(Theming.rowHeight * 1.15)
    radius: Math.min(Theming.radius * 2, Math.min(width, height) / 2)
    color: Theming.withAlpha(Theming.surface, 0.5)
    border.color: {
        if (root.isError)
            return Theming.error;

        if (root.isAuthenticating || root.buffer !== "")
            return Theming.primary;

        return Theming.outline;
    }
    border.width: 2

    // Lock icon
    MatusIcon {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theming.spacingMd
        font.pixelSize: Theming.iconSize
        text: "lock"
        color: Theming.surfaceVariantOn
    }

    // Password area: placeholder, dots and cursor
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
            opacity: root.buffer === "" ? 1 : 0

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
                model: root.buffer.length

                Rectangle {
                    radius: Math.min(Theming.radiusHandle, width / 2)
                    width: 12
                    height: 12
                    color: Theming.surfaceOn
                }
            }

            // Blinking cursor
            Rectangle {
                id: cursor

                property bool blink: true

                visible: root.buffer !== ""
                width: 2
                height: 25
                color: Theming.surfaceOn
                opacity: cursor.blink ? 1 : 0

                Timer {
                    running: cursor.visible
                    repeat: true
                    interval: 530
                    onTriggered: cursor.blink = !cursor.blink
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.plainDurationShort4
                    }
                }
            }
        }
    }

    // Submit button — 35×35 so height/2 always caps the radius, rendering it a circle
    Rectangle {
        radius: Math.min(Theming.radius * 2, Math.min(width, height) / 2)
        width: 35
        height: 35
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.rightMargin: 8
        color: root.buffer === "" ? Theming.surfaceVariant : Theming.primary

        MatusIcon {
            anchors.centerIn: parent
            font.pixelSize: Theming.iconSize
            text: "arrow_forward"
            color: root.buffer === "" ? Theming.surfaceOn : Theming.primaryOn
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.submitted()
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

        running: root.isError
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

        running: root.isAuthenticating && !root.isError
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

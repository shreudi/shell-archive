pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Glass password entry field: the censored bullets are morphing M3
// silhouettes that glide to the next curated preset on every keystroke
// (GPU-side 350ms morph, zero QML animation cost). Only compact presets are
// cycled so bullets stay dot-sized. Pixel sizes are deliberately unscaled to
// keep the lockscreen look consistent.
Item {
    id: root

    // --- Public API ---
    property string buffer: ""
    property bool isError: false
    property bool isAuthenticating: false

    // --- Local State ---
    // Compact presets only, so bullets stay dot-sized. Bullet i always keeps
    // shapeCycle[i], assigned once at spawn and never reshuffled.
    readonly property var shapeCycle: ["Circle", "Diamond", "Cookie9Sided", "Flower", "Clover4Leaf", "Sunny", "Gem", "Oval"]

    readonly property color dotColor: {
        if (root.isError)
            return Theming.errorContainerOn;
        if (root.isAuthenticating)
            return Theming.primaryOn;
        if (root.buffer !== "")
            return Theming.primaryContainerOn;
        return Theming.surfaceOn;
    }

    signal submitted

    implicitHeight: Math.round(Theming.rowHeight * 1.15)

    // Glass pill background
    Rectangle {
        id: fieldBg

        anchors.fill: parent
        radius: Math.min(Theming.radius * 2, Math.min(width, height) / 2)
        color: {
            if (root.isError)
                return Theming.withAlpha(Theming.errorContainer, 0.45);
            if (root.isAuthenticating)
                return Theming.withAlpha(Theming.primary, 0.5);
            if (root.buffer !== "")
                return Theming.withAlpha(Theming.primaryContainer, 0.35);
            return Theming.withAlpha(Theming.surface, 0.22);
        }
        border.color: {
            if (root.isError)
                return Theming.error;

            if (root.isAuthenticating || root.buffer !== "")
                return Theming.primary;

            return Theming.outline;
        }
        border.width: 2

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.DefaultEffects
            }
        }

        Behavior on border.color {
            MatusColorAnim {
                type: MatusAnim.DefaultEffects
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

    // Lock icon
    MatusIcon {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theming.spacingMd
        font.pixelSize: Theming.iconSize
        text: "lock"
        color: root.buffer === "" ? Theming.surfaceVariantOn : root.dotColor
    }

    // Password area: placeholder, morphing bullets and cursor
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

        MatusText {
            anchors.centerIn: parent
            size: Theming.fontSizeNormal
            text: "Enter your password"
            color: Theming.surfaceVariantOn
            opacity: root.buffer === "" ? 1 : 0

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }
        }

        RowLayout {
            id: dotsRow

            anchors.centerIn: parent
            spacing: Theming.spacingSm

            Repeater {
                model: root.buffer.length

                // Each bullet keeps its shape for life — assigned once by
                // position, never reshuffled while typing.
                delegate: MaterialShape {
                    required property int index

                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    shapeString: root.shapeCycle[index % root.shapeCycle.length]
                    color: root.dotColor

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }
            }
        }

        // Blinking cursor gliding behind the dots: overlay positioned at the
        // row end with its own x glide, so it trails smoothly instead of
        // jumping with the reflowing row.
        Rectangle {
            id: cursor

            property bool blink: true

            visible: root.buffer !== ""
            width: 2
            height: 25
            anchors.verticalCenter: parent.verticalCenter
            x: dotsRow.x + dotsRow.width + Theming.spacingSm
            color: root.dotColor
            opacity: cursor.blink ? 1 : 0

            Timer {
                running: cursor.visible
                repeat: true
                interval: 530
                onTriggered: cursor.blink = !cursor.blink
            }

            Behavior on x {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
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
            MatusColorAnim {
                type: MatusAnim.DefaultEffects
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
}

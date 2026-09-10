pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Circular power button with hold-to-confirm progress fill (from SDDM PowerButton).
// Size is deliberately unscaled to keep the lockscreen look consistent.
Rectangle {
    id: root

    // --- Public API ---
    property string iconText: ""
    property color normalColor: Theming.surfaceOn
    property color hoverColor: Theming.primary
    property bool requireHold: true

    // --- Local State ---
    property real holdProgress: 0

    signal triggered
    signal focusRequested
    signal holdStarted
    signal holdCancelled

    width: 70
    height: 70
    radius: width / 2
    color: Theming.withAlpha(Theming.surface, hoverMA.containsMouse ? 0.4 : 0.2)
    border.color: hoverMA.containsMouse ? Theming.withAlpha(hoverColor, 0.7) : Theming.withAlpha(Theming.outline, 0.4)
    border.width: 2

    MatusIcon {
        anchors.centerIn: parent
        font.pixelSize: Theming.iconSizeLg
        text: root.iconText
        color: hoverMA.containsMouse ? root.hoverColor : root.normalColor

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.DefaultEffects
            }
        }
    }

    // Mask source for the progress fill
    Item {
        id: progressMask

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: "white"
        }
    }

    // Hold progress fill
    Item {
        anchors.fill: parent
        visible: root.holdProgress > 0
        layer.enabled: visible
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: progressMask
            maskSpreadAtMin: 1
            maskThresholdMin: 0.5
        }

        Rectangle {
            anchors.fill: parent
            color: Theming.withAlpha(root.hoverColor, 0.12)
        }

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * root.holdProgress
            color: Theming.withAlpha(root.hoverColor, 0.4)
        }
    }

    MouseArea {
        id: hoverMA

        property bool holding: false

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: {
            if (!root.requireHold)
                return;

            holding = true;
            holdAnim.start();
            root.holdStarted();
        }
        onReleased: {
            if (!root.requireHold)
                return;

            holding = false;
            holdAnim.stop();
            root.holdProgress = 0;
            root.holdCancelled();
        }
        onClicked: {
            if (root.requireHold)
                return;

            root.triggered();
            root.focusRequested();
        }
        onExited: {
            if (!root.requireHold)
                return;

            holding = false;
            holdAnim.stop();
            root.holdProgress = 0;
            root.holdCancelled();
        }
    }

    NumberAnimation on holdProgress {
        id: holdAnim

        from: 0
        to: 1
        duration: 800
        running: false
        onFinished: {
            if (hoverMA.holding) {
                hoverMA.holding = false;
                root.holdProgress = 0;
                root.triggered();
                root.focusRequested();
            }
        }
    }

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
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    property string iconText: ""
    property color normalColor: Theming.surfaceOn
    property color hoverColor: Theming.primary
    property var onClickedAction: null
    property var onRestoreFocus: null
    property bool requireHold: true
    property real _holdProgress: 0

    signal clicked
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
            ColorAnimation {
                duration: Theming.plainDurationShort4
            }
        }
    }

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

    Item {
        anchors.fill: parent
        visible: root._holdProgress > 0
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
            width: parent.width * root._holdProgress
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
            root._holdProgress = 0;
            root.holdCancelled();
        }
        onClicked: {
            if (root.requireHold)
                return;

            if (root.onClickedAction)
                root.onClickedAction();

            if (root.onRestoreFocus)
                root.onRestoreFocus();
        }
        onExited: {
            if (!root.requireHold)
                return;

            holding = false;
            holdAnim.stop();
            root._holdProgress = 0;
            root.holdCancelled();
        }
    }

    NumberAnimation on _holdProgress {
        id: holdAnim

        from: 0
        to: 1
        duration: 800
        running: false
        onFinished: {
            if (hoverMA.holding) {
                hoverMA.holding = false;
                root._holdProgress = 0;
                if (root.onClickedAction)
                    root.onClickedAction();

                if (root.onRestoreFocus)
                    root.onRestoreFocus();
            }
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

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false

    readonly property int panelWidth: 520

    property real _openProgress: 0
    readonly property real _overshoot: Math.max(0, _openProgress - 1)
    property bool _animating: false

    function open() {
        if (!barWindow || !barWindow.screen)
            return;

        const screen = barWindow.screen;
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        bgWindow.visible = true;
        contentWindow.visible = true;
        contentRect.height = Qt.binding(() => launcherContent.implicitHeight + Theming.panelPadding * 2);
        isOpen = true;
        _openProgress = 1;
        launcherContent.reset();
        Qt.callLater(function() {
            launcherContent.forceSearchFocus();
        });
        MatusLogger.log("Launcher", "Opened");
    }

    function close() {
        contentRect.height = contentRect.height;
        isOpen = false;
        _openProgress = 0;
        MatusLogger.log("Launcher", "Closed");
    }

    function toggle() {
        isOpen ? close() : open();
    }

    onIsOpenChanged: {
        _animating = true;
    }

    Component.onCompleted: {
        bgWindow.visible = true;
        contentWindow.visible = true;
        Qt.callLater(function() {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    Behavior on _openProgress {
        NumberAnimation {
            duration: Theming.plainDurationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultSpatial
            onRunningChanged: {
                if (!running && root._animating) {
                    root._animating = false;
                    if (!root.isOpen) {
                        contentWindow.visible = false;
                        bgWindow.visible = false;
                    }
                }
            }
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "launcher"
        description: "Toggle app launcher"
        onPressed: root.toggle()
    }

    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:launcher:bg"
        WlrLayershell.layer: WlrLayershell.Top
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

        Rectangle {
            anchors.fill: parent
            color: Theming.withAlpha(Theming.scrim, Theming.opacityScrimHeavy)
            opacity: Math.min(1, root._openProgress)

            Behavior on opacity {
                NumberAnimation {
                    duration: Theming.motionDurationDefaultEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveDefaultEffects
                }
            }
        }

    }

    PanelWindow {
        id: contentWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:launcher"
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: contentWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            left: true
            right: true
            top: true
            bottom: true
        }

        Rectangle {
            id: contentRect

            readonly property real _slideOffset: -(contentRect.height + 5) * Math.max(0, 1 - root._openProgress)
            readonly property real _bounceOffset: MatusConfig.animOvershootEnabled ? root._overshoot * Theming.panelOvershootOffset : 0

            width: root.panelWidth
            height: 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: contentRect._slideOffset + contentRect._bounceOffset
            radius: Theming.radiusLg
            color: Theming.surfaceContainer
            clip: true
            opacity: Math.min(1, root._openProgress)
            visible: root._openProgress > 0.01
            layer.enabled: root._animating
            layer.smooth: root._animating
            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    root.close();
                    event.accepted = true;
                } else {
                    event.accepted = false;
                }
            }

            LauncherContent {
                id: launcherContent

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.panelPadding
                onCloseRequested: root.close()
            }

        }

    }

}

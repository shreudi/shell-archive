import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Components
import qs.Core

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false

    readonly property int panelWidth: 520
    readonly property int panelMaxHeight: 560
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0

    function open() {
        if (!barWindow || !barWindow.screen)
            return ;

        const screen = barWindow.screen;
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;
        MatusLogger.log("Launcher", "Opened");
    }

    function close() {
        isOpen = false;
        MatusLogger.log("Launcher", "Closed");
    }

    function toggle() {
        isOpen ? close() : open();
    }

    GlobalShortcut {
        appid: "matushell"
        name: "launcher"
        description: "Toggle app launcher"
        onPressed: root.toggle()
    }

    Component.onCompleted: {
        bgWindow.visible = true;
        contentWindow.visible = true;
        Qt.callLater(function() {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
        }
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
            opacity: panelAnim.panelOpacity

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
        implicitWidth: root.panelWidth + root._overshootBuffer * 2
        implicitHeight: root.panelMaxHeight + root._overshootBuffer * 2

        anchors {
            left: true
            top: true
        }

        Item {
            id: contentHost

            width: root.panelWidth + root._overshootBuffer * 2
            height: root.panelMaxHeight + root._overshootBuffer * 2

            Rectangle {
                id: contentRect

                x: root._overshootBuffer
                width: root.panelWidth
                height: launcherContent.implicitHeight + Theming.panelPadding * 2
                radius: Theming.radiusLg
                color: Theming.surfaceContainer
                clip: true
                opacity: panelAnim.panelOpacity
                scale: panelAnim.panelScale
                transformOrigin: Item.Center
                y: root._overshootBuffer + panelAnim.panelOffsetY
                layer.enabled: panelAnim._animating
                layer.smooth: panelAnim._animating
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

}

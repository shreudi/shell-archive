import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false

    readonly property int panelWidth: 520
    readonly property real _bulge: 10
    readonly property real _baseBulge: 100

    property real _openProgress: 0
    readonly property real _overshoot: Math.max(0, _openProgress - 1)
    property bool _animating: false

    function open() {
        if (!barWindow || !barWindow.screen)
            return;

        const screen = barWindow.screen;
        contentWindow.screen = screen;
        contentWindow.visible = true;
        contentRect.height = Qt.binding(() => launcherContent.implicitHeight + Theming.panelPadding * 2 + root._bulge);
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
        contentWindow.visible = true;
        Qt.callLater(function() {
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
                    if (!root.isOpen)
                        contentWindow.visible = false;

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

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

        Item {
            id: contentRect

            readonly property real _slideOffset: -(contentRect.height + 5) * Math.max(0, 1 - root._openProgress)
            readonly property real _bounceOffset: MatusConfig.animOvershootEnabled ? root._overshoot * Theming.panelOvershootOffset : 0

            width: root.panelWidth + root._bulge * 2
            height: 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: contentRect._slideOffset + contentRect._bounceOffset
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

            Shape {
                id: blobShape

                property real r: Theming.radiusLg
                property real w: contentRect.width
                property real h: contentRect.height
                property real nomX: root._bulge
                property real nomY: root._bulge
                property real nomW: root.panelWidth
                property real nomH: Math.max(0, contentRect.height - root._bulge)

                anchors.fill: parent

                ShapePath {
                    fillColor: Theming.surfaceContainer
                    strokeColor: "transparent"

                    // 1. Start bottom-left, flared out for the jelly base
                    PathMove {
                        x: blobShape.nomX - root._baseBulge
                        y: blobShape.h
                    }

                    // 2. Bottom-left concave curve (the "jelly" fillet)
                    // It flattens out to the screen edge and curves up to meet the straight wall
                    PathQuad {
                        x: blobShape.nomX
                        y: blobShape.h - (root._baseBulge * 0.4) // Adjust the 0.4 to make the curve climb higher or lower up the wall
                        controlX: blobShape.nomX
                        controlY: blobShape.h
                    }

                    // 3. Straight line up the left wall
                    PathLine {
                        x: blobShape.nomX
                        y: blobShape.nomY + blobShape.r
                    }

                    // 4. Top-left convex rounded corner
                    PathArc {
                        x: blobShape.nomX + blobShape.r
                        y: blobShape.nomY
                        radiusX: blobShape.r
                        radiusY: blobShape.r
                        useLargeArc: false
                        direction: PathArc.Clockwise
                    }

                    // 5. Straight line across the completely flat top
                    PathLine {
                        x: blobShape.nomX + blobShape.nomW - blobShape.r
                        y: blobShape.nomY
                    }

                    // 6. Top-right convex rounded corner
                    PathArc {
                        x: blobShape.nomX + blobShape.nomW
                        y: blobShape.nomY + blobShape.r
                        radiusX: blobShape.r
                        radiusY: blobShape.r
                        useLargeArc: false
                        direction: PathArc.Clockwise
                    }

                    // 7. Straight line down the right wall
                    PathLine {
                        x: blobShape.nomX + blobShape.nomW
                        y: blobShape.h - (root._baseBulge * 0.4)
                    }

                    // 8. Bottom-right concave curve (the right jelly base flaring out)
                    PathQuad {
                        x: blobShape.nomX + blobShape.nomW + root._baseBulge
                        y: blobShape.h
                        controlX: blobShape.nomX + blobShape.nomW
                        controlY: blobShape.h
                    }
                    // 9. Close the shape perfectly flat across the bottom
                    PathLine {
                        x: blobShape.nomX - root._baseBulge
                        y: blobShape.h
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: function(event) {
                    event.accepted = true;
                }
            }

            Item {
                id: contentFrame

                x: root._bulge
                y: root._bulge
                width: root.panelWidth
                height: parent.height - root._bulge
                clip: true

                LauncherContent {
                    id: launcherContent

                    anchors.fill: parent
                    anchors.margins: Theming.panelPadding
                    onCloseRequested: root.close()
                }
            }

        }

    }

}

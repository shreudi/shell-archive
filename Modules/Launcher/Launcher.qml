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
    readonly property real _baseBulge: MatusConfig.launcherHuggingStrength
    property real _openProgress: 0
    readonly property real _overshoot: Math.max(0, _openProgress - 1)
    property bool _animating: false

    function open() {
        if (!barWindow || !barWindow.screen)
            return ;

        const screen = barWindow.screen;
        contentWindow.screen = screen;
        contentWindow.visible = true;
        // Bind height dynamically based on content + margins
        contentRect.height = Qt.binding(() => {
            return launcherContent.implicitHeight + Theming.panelPaddingLg * 2 + root._baseBulge;
        });
        isOpen = true;
        _openProgress = 1;
        launcherContent.reset();
        Qt.callLater(function() {
            launcherContent.forceSearchFocus();
        });
        MatusLogger.log("Launcher", "Opened");
    }

    function openClipboard() {
        if (!barWindow || !barWindow.screen)
            return ;

        const screen = barWindow.screen;
        contentWindow.screen = screen;
        contentWindow.visible = true;
        contentRect.height = Qt.binding(() => {
            return launcherContent.implicitHeight + Theming.panelPaddingLg * 2 + root._baseBulge;
        });
        isOpen = true;
        _openProgress = 1;
        launcherContent.reset();
        launcherContent._switchToClipboardMode();
        Qt.callLater(function() {
            launcherContent.forceSearchFocus();
        });
        MatusLogger.log("Launcher", "Opened clipboard");
    }

    function toggleClipboard() {
        if (isOpen && launcherContent.mode === "clipboard")
            close();
        else
            openClipboard();
    }

    function openCalculator() {
        if (!barWindow || !barWindow.screen)
            return ;

        const screen = barWindow.screen;
        contentWindow.screen = screen;
        contentWindow.visible = true;
        contentRect.height = Qt.binding(() => {
            return launcherContent.implicitHeight + Theming.panelPaddingLg * 2 + root._baseBulge;
        });
        isOpen = true;
        _openProgress = 1;
        launcherContent.reset();
        launcherContent._switchToCalculatorMode("");
        Qt.callLater(function() {
            launcherContent.forceSearchFocus();
        });
        MatusLogger.log("Launcher", "Opened calculator");
    }

    function toggleCalculator() {
        if (isOpen && launcherContent.mode === "calculator")
            close();
        else
            openCalculator();
    }

    function close() {
        // Break the binding to freeze height during close animation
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

        // Background click-to-close area
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

        Item {
            id: contentRect

            readonly property real _slideOffset: -(contentRect.height + 5) * Math.max(0, 1 - root._openProgress)
            readonly property real _bounceOffset: MatusConfig.animOvershootEnabled ? root._overshoot * Theming.panelOvershootOffset : 0

            width: root.panelWidth + root._baseBulge * 2
            height: 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: contentRect._slideOffset + contentRect._bounceOffset
            opacity: Math.min(1, root._openProgress)
            visible: root._openProgress > 0.01
            // use layer enabled when not animating to improve fps
            layer.enabled: root._animating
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
                property real h: contentRect.height + contentRect._bounceOffset // increased with bounce offset to keep bottom fully sticked to bottom screen
                property real nomX: root._baseBulge
                property real nomY: root._baseBulge
                property real nomW: root.panelWidth

                preferredRendererType: Shape.CurveRenderer
                anchors.fill: parent

                ShapePath {
                    fillColor: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                    strokeColor: "transparent"

                    // 1. FLOOR START: Start far to the bottom-left
                    PathMove {
                        x: blobShape.nomX - root._baseBulge
                        y: blobShape.h
                    }

                    // 2. LEFT EMERGING CURVE ("Jelly Drop")
                    PathCubic {
                        x: blobShape.nomX
                        y: blobShape.h - (root._baseBulge * 0.8)
                        control1X: blobShape.nomX - (root._baseBulge * 0.5)
                        control1Y: blobShape.h
                        control2X: blobShape.nomX
                        control2Y: blobShape.h - (root._baseBulge * 0.2)
                    }

                    // 3. FULLY FLAT LEFT WALL
                    // X is strictly locked to `nomX` all the way up.
                    PathLine {
                        x: blobShape.nomX
                        y: blobShape.nomY + blobShape.r
                    }

                    // 4. PERFECTLY ROUNDED TOP-LEFT CORNER
                    PathArc {
                        x: blobShape.nomX + blobShape.r
                        y: blobShape.nomY
                        radiusX: blobShape.r
                        radiusY: blobShape.r
                        useLargeArc: false
                        direction: PathArc.Clockwise
                    }

                    // 5. FULLY FLAT TOP EDGE
                    // Y is strictly locked to `nomY` all the way across.
                    PathLine {
                        x: blobShape.nomX + blobShape.nomW - blobShape.r
                        y: blobShape.nomY
                    }

                    // 6. PERFECTLY ROUNDED TOP-RIGHT CORNER
                    PathArc {
                        x: blobShape.nomX + blobShape.nomW
                        y: blobShape.nomY + blobShape.r
                        radiusX: blobShape.r
                        radiusY: blobShape.r
                        useLargeArc: false
                        direction: PathArc.Clockwise
                    }

                    // 7. FULLY FLAT RIGHT WALL
                    // X is strictly locked to `nomX + nomW` all the way down.
                    PathLine {
                        x: blobShape.nomX + blobShape.nomW
                        y: blobShape.h - (root._baseBulge * 0.8)
                    }

                    // 8. RIGHT EMERGING CURVE ("Jelly Drop")
                    PathCubic {
                        x: blobShape.nomX + blobShape.nomW + root._baseBulge
                        y: blobShape.h
                        control1X: blobShape.nomX + blobShape.nomW
                        control1Y: blobShape.h - (root._baseBulge * 0.2)
                        control2X: blobShape.nomX + blobShape.nomW + (root._baseBulge * 0.5)
                        control2Y: blobShape.h
                    }

                    // 9. FULLY FLAT BOTTOM FLOOR
                    // Y is strictly locked to `h` to close the shape evenly.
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

                x: root._baseBulge
                y: root._baseBulge
                width: root.panelWidth
                height: parent.height - root._baseBulge
                clip: true

                LauncherContent {
                    id: launcherContent

                    anchors.fill: parent
                    anchors.margins: Theming.panelPaddingLg
                    onCloseRequested: root.close()
                }

            }

        }

    }

    // use motion effects instead of spatial for a smoother animation for the actual launcher
    // the content already bounces
    Behavior on _openProgress {
        NumberAnimation {
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
            onRunningChanged: {
                if (!running && root._animating) {
                    root._animating = false;
                    if (!root.isOpen)
                        contentWindow.visible = false;

                }
            }
        }

    }

}

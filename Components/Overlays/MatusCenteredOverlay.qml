import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    // --- Public API ---
    property var barWindow: null
    property bool isOpen: false
    property int modalWidth: 400
    property int modalHeight: 400
    property string windowNamespace: ""
    default property alias contentData: contentSlot.data

    // --- Animation Config ---
    property string animationType: "scale"
    property int animationDuration: Theming.motionDurationFastSpatial
    property real animationScaleCollapsed: 0.94
    property real animationOffset: 12
    property var animationEnterCurve: Theming.motionCurveDefaultEffects
    property var animationExitCurve: Theming.motionCurveFastEffects

    // --- Local State ---
    property bool _animating: false
    property real _openProgress: isOpen ? 1 : 0

    readonly property real animX: animationType === "slide" ? 15 * (1 - _openProgress) : 0
    readonly property real animY: animationType === "slide" ? -30 * (1 - _openProgress) : animationOffset * (1 - _openProgress)
    readonly property real scaleValue: animationScaleCollapsed + (1.0 - animationScaleCollapsed) * _openProgress
    readonly property real opacityValue: isOpen ? 1 : Math.min(1, _openProgress)

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        if (!barWindow || isOpen)
            return;

        isOpen = true;
        Qt.callLater(function () {
            const screen = barWindow.screen;
            if (!screen)
                return;

            panelWindow.screen = screen;
            panelWindow.visible = true;
            MatusFocusGrab.register(panelWindow);
            if (contentSlot.children.length > 0)
                contentSlot.children[0].forceActiveFocus();
            else
                animatedWrapper.forceActiveFocus();
        });
    }

    function close() {
        MatusFocusGrab.unregister(panelWindow);
        isOpen = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    onIsOpenChanged: {
        _animating = true;
        _openProgress = isOpen ? 1 : 0;
    }

    Connections {
        function onDismissed() {
            if (root.isOpen)
                root.closeRequested();
        }

        target: MatusFocusGrab
    }

    // --- Child Objects ---
    Behavior on _openProgress {
        NumberAnimation {
            duration: root.animationDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.isOpen ? root.animationEnterCurve : root.animationExitCurve
            onRunningChanged: {
                if (!running && root._animating) {
                    root._animating = false;
                    if (!root.isOpen) {
                        panelWindow.visible = false;
                        root.closeFinished();
                    }
                }
            }
        }
    }

    PanelWindow {
        id: panelWindow

        visible: false
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: root.windowNamespace
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: panelWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        mask: Region {
            item: animatedWrapper
        }

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Item {
            id: centeringContainer

            anchors.centerIn: parent
            width: root.modalWidth
            height: root.modalHeight

            Item {
                id: animatedWrapper

                anchors.fill: parent
                focus: true
                opacity: root.opacityValue
                scale: root.scaleValue
                x: root.animX
                y: root.animY
                transformOrigin: Item.Center

                Keys.onPressed: function (event) {
                    if (event.key === Qt.Key_Escape) {
                        root.closeRequested();
                        event.accepted = true;
                    }
                }

                // Consume clicks inside the card and return focus to the wrapper.
                MouseArea {
                    anchors.fill: parent
                    onClicked: function (event) {
                        animatedWrapper.forceActiveFocus();
                        event.accepted = true;
                    }
                }

                Rectangle {
                    id: bgRect

                    anchors.fill: parent
                    color: Theming.surfaceContainer
                    opacity: MatusConfig.baseTransparency
                    radius: Theming.radiusLg
                    layer.enabled: true
                    layer.smooth: true

                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: Theming.shellShadowColor
                        shadowOpacity: Theming.shellShadowOpacity
                        shadowBlur: Theming.shellShadowBlur
                        shadowVerticalOffset: Theming.shellShadowOffsetY
                        shadowHorizontalOffset: Theming.shellShadowOffsetX
                    }
                }

                Item {
                    id: contentSlot

                    anchors.fill: parent
                }
            }
        }
    }
}

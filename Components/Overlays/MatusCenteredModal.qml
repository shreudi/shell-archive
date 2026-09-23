import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    // --- Public API ---
    property var bar: null
    property bool isOpen: false
    property int modalWidth: 400
    property int modalHeight: 400
    property color surfaceColor: Theming.surface
    property string windowNamespace: ""
    default property alias contentData: contentSlot.data

    // --- Animation Config ---
    property string animationType: "scale"
    property int animationDuration: MatusMotion.durationFastSpatial
    property real animationScaleCollapsed: 0.94
    property real animationOffset: 12
    property var animationEnterCurve: MatusMotion.curveDefaultEffects
    property var animationExitCurve: MatusMotion.curveFastEffects

    // --- Local State ---
    property bool animating: false
    property real openProgress: isOpen ? 1 : 0

    readonly property real animX: animationType === "slide" ? 15 * (1 - openProgress) : 0
    readonly property real animY: animationType === "slide" ? -30 * (1 - openProgress) : animationOffset * (1 - openProgress)
    readonly property real scaleValue: animationScaleCollapsed + (1.0 - animationScaleCollapsed) * openProgress
    readonly property real opacityValue: isOpen ? 1 : Math.min(1, openProgress)

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        if (!bar || isOpen)
            return;

        isOpen = true;
        Qt.callLater(function () {
            const screen = bar.screen;
            if (!screen)
                return;

            panelWindow.screen = screen;
            panelWindow.visible = true;
            if (contentSlot.children.length > 0)
                contentSlot.children[0].forceActiveFocus();
            else
                animatedWrapper.forceActiveFocus();
        });
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    onIsOpenChanged: {
        animating = true;
        openProgress = isOpen ? 1 : 0;
    }

    // --- Child Objects ---
    Behavior on openProgress {
        NumberAnimation {
            duration: root.animationDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.isOpen ? root.animationEnterCurve : root.animationExitCurve
            onRunningChanged: {
                if (!running && root.animating) {
                    root.animating = false;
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

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // Fullscreen dark scrim + click-outside catcher.
        Rectangle {
            anchors.fill: parent
            color: Theming.withAlpha(Theming.scrim, Theming.opacityScrim * root.openProgress)
            visible: root.openProgress > 0

            MouseArea {
                anchors.fill: parent
                onClicked: root.closeRequested()
            }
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
                // hoverEnabled turns this into a full-card hover sink (gotchas
                // §14): confirm popup bodies re-instantiate on every open and
                // power menu rows materialize under a stationary cursor.
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: function (event) {
                        animatedWrapper.forceActiveFocus();
                        event.accepted = true;
                    }
                }

                Rectangle {
                    id: bgRect

                    anchors.fill: parent
                    color: root.surfaceColor
                    opacity: MatusConfig.appearance.baseTransparency
                    radius: Theming.radiusLg
                    // Layer exists only for the shadow — skip the FBO pass entirely when shadows are off.
                    layer.enabled: MatusConfig.appearance.shadowsEnabled
                    layer.smooth: true

                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: Theming.modalShadowColor
                        shadowOpacity: Theming.modalShadowOpacity
                        shadowBlur: Theming.modalShadowBlur
                        shadowVerticalOffset: Theming.modalShadowOffsetY
                        shadowHorizontalOffset: Theming.modalShadowOffsetX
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

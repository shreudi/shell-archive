import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    // API Properties
    property var barWindow: null
    property bool isOpen: false
    property int modalWidth: 400
    property int modalHeight: 400
    property string windowNamespace: ""
    // Fast Spatial is the default; Settings overrides to Default Spatial for its larger panel
    property int spatialDuration: Theming.motionDurationFastSpatial
    property var spatialCurve: Theming.motionCurveDefaultSpatial
    default property alias contentData: contentSlot.data

    signal closeRequested()
    signal closeFinished()

    function open() {
        if (!barWindow || isOpen)
            return ;

        isOpen = true;
        // Defer window mapping to the next event-loop tick so the click event
        // (and its ripple animation) finishes processing before the scene graph
        // initializes the new surface. Synchronous mapping under
        // QSG_RENDER_LOOP=threaded blocks the GUI thread during FBO/shader
        // allocation, freezing the ripple and triggering duplicate press events.
        Qt.callLater(function() {
            const screen = barWindow.screen;
            if (!screen)
                return ;

            panelWindow.screen = screen;
            panelWindow.visible = true;
            if (contentSlot.children.length > 0)
                contentSlot.children[0].forceActiveFocus();
            else
                animatedWrapper.forceActiveFocus();
        });
    }

    // Close the panel
    function close() {
        isOpen = false;
    }

    // Toggle open/close
    function toggle() {
        isOpen ? close() : open();
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        spatialDuration: root.spatialDuration
        spatialCurve: root.spatialCurve
        onCloseFinished: {
            panelWindow.visible = false;
            root.closeFinished();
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

        // Scrim overlay
        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Item {
            id: animatedWrapper

            focus: true
            anchors.centerIn: parent
            anchors.verticalCenterOffset: panelAnim.panelOffsetY
            width: root.modalWidth
            height: root.modalHeight
            opacity: panelAnim.panelOpacity
            scale: panelAnim.panelScale
            transformOrigin: Item.Center
            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    root.closeRequested();
                    event.accepted = true;
                }
            }

            // Consume clicks inside the card and blur focused inputs
            MouseArea {
                anchors.fill: parent
                onClicked: function(event) {
                    animatedWrapper.forceActiveFocus();
                    event.accepted = true;
                }
            }

            // Background separated from content so MultiEffect shadow does not distort text/icons
            // ponytail: follows ScreenFrameContent.qml parent shadow flattening pattern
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

            // Content rendered above bgRect so it is unaffected by the shadow effect
            Item {
                id: contentSlot

                anchors.fill: parent
            }
        }
    }
}

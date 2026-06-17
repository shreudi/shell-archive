import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components

Item {
    id: root

    // API Properties
    property var barWindow: null
    property bool isOpen: false
    property int modalWidth: 400
    property int modalHeight: 400
    property string windowNamespace: ""

    default property alias contentData: contentSlot.data

    signal closeRequested()
    signal closeFinished()

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        panelWindow.screen = screen;
        panelWindow.visible = true;
        isOpen = true;
        Qt.callLater(function() {
            if (contentSlot.children.length > 0) {
                contentSlot.children[0].forceActiveFocus();
            } else {
                modalCard.forceActiveFocus();
            }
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
        onCloseFinished: {
            panelWindow.visible = false;
            root.closeFinished();
        }
    }

    PanelWindow {
        id: panelWindow

        visible: false
        color: "transparent"
        exclusiveZone: 0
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

        Rectangle {
            id: modalCard

            focus: true
            anchors.centerIn: parent
            anchors.verticalCenterOffset: panelAnim.panelOffsetY
            width: root.modalWidth
            height: root.modalHeight
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
            radius: Theming.radiusLg
            opacity: panelAnim.panelOpacity
            scale: panelAnim.panelScale
            transformOrigin: Item.Center
            layer.enabled: panelAnim._animating
            layer.smooth: panelAnim._animating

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
                    modalCard.forceActiveFocus();
                    event.accepted = true;
                }
            }

            Item {
                id: contentSlot

                anchors.fill: parent
            }
        }
    }
}

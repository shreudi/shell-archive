import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Core

Item {
    id: root

    // --- Public API ---
    property var barWindow: null
    property bool isOpen: false
    property int modalWidth: 400
    property int modalHeight: 400
    property string windowNamespace: ""
    // Fast Spatial is the default; Settings overrides to Default Spatial for its larger panel.
    property int spatialDuration: Theming.motionDurationFastSpatial
    property var spatialCurve: Theming.motionCurveDefaultSpatial
    default property alias contentData: contentSlot.data

    // Saved workspace before panel open — prevents Hyprland from reopening a
    // hidden special workspace when the layer surface is destroyed on close.
    property var savedWs: null

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        if (!barWindow || isOpen)
            return;

        isOpen = true;
        savedWs = Hyprland.focusedWorkspace ? { id: Hyprland.focusedWorkspace.id, name: Hyprland.focusedWorkspace.name } : null;
        // Defer window mapping to next tick so the click ripple animation finishes before
        // the scene graph initializes the surface (synchronous mapping freezes the ripple
        // and can trigger duplicate press events under threaded render loop).
        Qt.callLater(function () {
            const screen = barWindow.screen;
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

    // --- Child Objects ---
    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        spatialDuration: root.spatialDuration
        spatialCurve: root.spatialCurve
        onCloseFinished: {
            panelWindow.visible = false;
            // Hyprland's focus restoration after layer surface destruction can
            // reopen a hidden special workspace. Refocus the pre-panel workspace.
            var ws = root.savedWs;
            Qt.callLater(function () {
                if (ws && ws.id > 0 && Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id < 0)
                    Hyprland.dispatch("workspace " + ws.name);
            });
            root.closeFinished();
        }
    }

    PanelWindow {
        id: panelWindow

        visible: false
        color: "transparent"
        // ExclusionMode.Ignore (-1 in protocol) detaches from compositor usable-area math so
        // anchors.centerIn places the modal in the true physical monitor center, not offset
        // by the bar's exclusive zone. See docs/constraints/gotchas.md §9.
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

        // Scrim — click outside the card to close.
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
            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_Escape) {
                    root.closeRequested();
                    event.accepted = true;
                }
            }

            // Consume clicks inside the card and return focus to the wrapper (blurs text inputs).
            MouseArea {
                anchors.fill: parent
                onClicked: function (event) {
                    animatedWrapper.forceActiveFocus();
                    event.accepted = true;
                }
            }

            // Background separated from content so the MultiEffect shadow doesn't distort text/icons.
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

            // Content rendered above bgRect so it is unaffected by the shadow effect.
            Item {
                id: contentSlot

                anchors.fill: parent
            }
        }
    }
}

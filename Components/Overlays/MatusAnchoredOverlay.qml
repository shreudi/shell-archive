pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import qs.Core
import qs.Components.Visual

Item {
    id: root

    // --- Public API ---
    property var barWindow: null
    property string toggleWidgetId: ""
    property bool isOpen: false
    property int popupWidth: 380
    property int popupHeight: 500
    property int contentHeight: 400
    property string windowNamespace: ""
    property string bgNamespace: ""
    property int spatialDuration: Theming.motionDurationFastSpatial
    property bool connectedMode: MatusConfig.connectedOverlay
    property alias contentRect: contentRect
    default property alias contentData: contentSlot.data

    readonly property int overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0

    // --- Anchoring & Layout State ---
    property string anchorSection: "right"
    readonly property bool isRight: anchorSection === "right"
    readonly property bool isLeft: anchorSection === "left"
    readonly property bool isMiddle: anchorSection === "middle"
    readonly property bool isConnected: connectedMode
    readonly property int bulge: Theming.radiusLg
    // Floating/waterdrop bars have rounded corners → blobs required on both sides.
    readonly property bool doubleBlobs: root.isConnected && (root.isMiddle || (barWindow && barWindow.isFloatingLayout))
    // Window width inflated to absorb spring bounce (floating) or connection blobs (connected).
    readonly property int effectiveOvershoot: isConnected ? (doubleBlobs ? root.bulge * 2 : root.bulge) : (root.overshootBuffer * 2)
    // Content X offset to prevent spring scaling from clipping against the window edge.
    readonly property int contentX: isConnected ? 0 : root.overshootBuffer
    // Zoom animation origin tracks which bar section the panel anchors to.
    readonly property int transformOrigin: isConnected ? (root.isRight ? Item.TopRight : (root.isLeft ? Item.TopLeft : Item.Top)) : Item.Center
    readonly property bool isBarHugging: MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "hugging"

    // --- Connected Mode "Sliding Curtain" Animation ---
    property real contentSpatialProgress: 0
    property var contentCurve: Theming.motionCurveDefaultEffects
    property int contentDuration: Theming.motionDurationDefaultEffects

    // --- Local Private State ---
    // Defers open until bar finishes its reveal animation.
    property bool pendingBarReveal: false
    // Guards pre-registration so it only runs once at boot.
    property bool preRegDone: false
    // Saved workspace before panel open — used to undo Hyprland's focus restoration
    // reopening a hidden special workspace when the layer surface is destroyed.
    property var savedWs: null

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        if (!barWindow || isOpen || pendingBarReveal)
            return;

        if (contentWindow.visible) {
            Qt.callLater(_performOpen);
            return;
        }
        MatusOverlays.activePopups++;
        if (barWindow.effectiveAutoHide && barWindow.revealProgress < 1) {
            pendingBarReveal = true;
            return;
        }
        // Defer mapping to next tick so click handler finishes before surface allocates.
        Qt.callLater(_performOpen);
    }

    function _performOpen() {
        const screen = barWindow.screen;
        if (!screen)
            return;

        anchorSection = barWindow.getSectionForWidget(toggleWidgetId);
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        var barW = barWindow.isFloatingLayout ? (barWindow.insetWidth * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow.isFloatingLayout ? ((barWindow.width - barW) / 2) : barWindow.frameInset;
        var marginSide = barLeft + Theming.barPadding;
        var flatSafeMargin = barLeft + (barWindow.isWaterdrop ? barWindow.barContentHeight / 2 : MatusConfig.barFlatRadius);
        contentWindow.WlrLayershell.margins.left = 0;
        contentWindow.WlrLayershell.margins.right = 0;
        if (root.anchorSection === "left")
            contentWindow.WlrLayershell.margins.left = (root.isConnected ? (barWindow.isFloatingLayout ? flatSafeMargin : barWindow.frameInset) : marginSide - root.overshootBuffer) - 20;
        else if (root.anchorSection === "right")
            contentWindow.WlrLayershell.margins.right = (root.isConnected ? (barWindow.isFloatingLayout ? flatSafeMargin : barWindow.frameInset) : marginSide - root.overshootBuffer) - 20;
        else if (root.anchorSection === "middle")
            contentWindow.WlrLayershell.margins.left = barWindow.getSectionAnchorX("middle", root.popupWidth, root.isConnected ? root.bulge : root.overshootBuffer) - 20;
        contentWindow.WlrLayershell.margins.top = root.isConnected ? barWindow.barBottomY : barWindow.barBottomY + Theming.barPadding - 20;
        bgWindow.visible = true;
        contentWindow.visible = true;
        savedWs = Hyprland.focusedWorkspace ? { id: Hyprland.focusedWorkspace.id, name: Hyprland.focusedWorkspace.name } : null;
        isOpen = true;
        Qt.callLater(function () {
            if (contentSlot.children.length > 0)
                contentSlot.children[0].forceActiveFocus();
            else
                contentHost.forceActiveFocus();
        });
    }

    // Briefly map/unmap at boot to pre-allocate Wayland surfaces and compile shaders.
    function _preRegister() {
        if (preRegDone)
            return;
        preRegDone = true;
        bgWindow.visible = true;
        contentWindow.visible = true;
        Qt.callLater(function () {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    function close() {
        if (pendingBarReveal) {
            pendingBarReveal = false;
            MatusOverlays.activePopups--;
            return;
        }
        isOpen = false;
    }

    function toggle() {
        if (pendingBarReveal) {
            close();
            return;
        }
        isOpen ? close() : open();
    }

    Component.onCompleted: if (MatusOverlays.shellReady)
        _preRegister()

    onIsOpenChanged: {
        contentDuration = isOpen ? Theming.motionDurationDefaultSpatial : Theming.motionDurationDefaultEffects;
        contentCurve = isOpen ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects;
        contentSpatialProgress = isOpen ? 1 : 0;
    }

    Connections {
        function onRevealProgressChanged() {
            if (root.pendingBarReveal && root.barWindow.revealProgress >= 1) {
                root.pendingBarReveal = false;
                root._performOpen();
            }
        }

        target: root.barWindow
        ignoreUnknownSignals: true
    }

    Connections {
        function onShellReadyChanged() {
            if (MatusOverlays.shellReady)
                root._preRegister();
        }

        target: MatusOverlays
    }

    // --- Child Objects ---
    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        spatialDuration: root.isConnected ? Theming.motionDurationDefaultEffects : Theming.motionDurationFastSpatial
        spatialCurve: root.isConnected ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
            MatusOverlays.activePopups--;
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

    // Scrim overlay window — full-screen click-catcher behind the panel.
    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: root.bgNamespace !== "" ? root.bgNamespace : (root.windowNamespace + ":bg")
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
            onClicked: root.closeRequested()
        }
    }

    // Content window (+40px shadow bleed room).
    PanelWindow {
        id: contentWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: root.windowNamespace
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: {
            if (!contentWindow.visible)
                return WlrKeyboardFocus.None;

            if (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.toplevels.values.length === 0)
                return WlrKeyboardFocus.None;

            return WlrKeyboardFocus.OnDemand;
        }
        implicitWidth: root.popupWidth + root.effectiveOvershoot + 40
        implicitHeight: root.popupHeight + 40
        anchors.left: root.anchorSection === "left" || root.anchorSection === "middle"
        anchors.right: root.anchorSection === "right"
        anchors.top: true

        Item {
            id: contentHost

            width: root.popupWidth + root.effectiveOvershoot + 40
            height: root.popupHeight + 40
            focus: true
            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_Escape) {
                    root.closeRequested();
                    event.accepted = true;
                }
            }

            // Translates/scales when floating; curtain-slides when connected.
            Item {
                id: animatedWrapper

                x: root.contentX + 20
                y: root.isConnected ? 0 : panelAnim.panelOffsetY + 20
                width: root.isConnected ? root.popupWidth + (root.doubleBlobs ? root.bulge * 2 : root.bulge) : root.popupWidth
                height: root.isConnected ? Math.max(0, root.contentHeight * root.contentSpatialProgress) : root.contentHeight
                opacity: root.isConnected ? 1 : panelAnim.panelOpacity
                scale: root.isConnected ? 1 : panelAnim.panelScale
                transformOrigin: root.transformOrigin
                layer.enabled: root.isConnected && panelAnim._animating
                layer.smooth: root.isConnected && panelAnim._animating

                // Flattens opaque backgrounds and shadows together to prevent shadow bleed.
                Item {
                    id: panelBackground

                    anchors.fill: parent
                    opacity: MatusConfig.baseTransparency
                    layer.enabled: true
                    layer.smooth: true
                    layer.effect: MultiEffect {
                        shadowEnabled: !root.isConnected || !root.isBarHugging
                        shadowColor: Theming.shellShadowColor
                        shadowOpacity: Theming.shellShadowOpacity
                        shadowBlur: Theming.shellShadowBlur
                        shadowVerticalOffset: Theming.shellShadowOffsetY
                        shadowHorizontalOffset: Theming.shellShadowOffsetX
                    }

                    Rectangle {
                        id: contentRect

                        visible: !root.isConnected
                        anchors.fill: parent
                        radius: Theming.radiusLg
                        color: Theming.surfaceContainer
                    }

                    // Blob mask shapes flattened under the shadow layer.
                    Item {
                        id: panelMaskShapes

                        visible: root.isConnected
                        anchors.fill: parent

                        ClippingRectangle {
                            // Overlap by 1px to fix FBO anti-aliasing seam with blobs.
                            x: root.isConnected && (root.isRight || root.doubleBlobs) ? root.bulge - 1 : 0
                            y: 0
                            width: root.popupWidth + (root.isConnected && root.doubleBlobs ? 2 : (root.isConnected && (root.isRight || root.isLeft) ? 1 : 0))
                            height: parent.height
                            color: Theming.surface
                            topLeftRadius: root.isConnected && root.isBarHugging && root.isLeft ? Theming.radiusLg : 0
                            topRightRadius: root.isConnected && root.isBarHugging && root.isRight ? Theming.radiusLg : 0
                            bottomLeftRadius: root.isConnected ? (root.isLeft && root.isBarHugging ? 0 : Theming.radiusLg) : 0
                            bottomRightRadius: root.isConnected ? (root.isRight && root.isBarHugging ? 0 : Theming.radiusLg) : 0
                        }

                        RoundCorner {
                            visible: root.isConnected && (root.isRight || root.doubleBlobs)
                            x: 0
                            y: 0
                            implicitSize: root.bulge
                            corner: RoundCorner.CornerEnum.TopRight
                            color: Theming.surface
                        }

                        RoundCorner {
                            visible: root.isConnected && (root.isLeft || root.doubleBlobs)
                            x: root.isConnected && root.doubleBlobs ? root.popupWidth + root.bulge : root.popupWidth
                            y: 0
                            implicitSize: root.bulge
                            corner: RoundCorner.CornerEnum.TopLeft
                            color: Theming.surface
                        }
                    }
                }

                // Viewport clip: reveals content as curtain grows in connected mode.
                Item {
                    id: contentClip

                    x: root.isConnected && (root.isRight || root.doubleBlobs) ? root.bulge : 0
                    y: 0
                    width: root.popupWidth
                    height: root.isConnected ? Math.max(0, root.contentHeight * root.contentSpatialProgress) : root.contentHeight
                    clip: root.isConnected

                    Item {
                        id: contentSlot

                        width: root.popupWidth
                        height: root.contentHeight
                        // Slides content upward in sync with curtain to mimic a sliding-down reveal.
                        y: root.isConnected ? -root.contentHeight * (1 - root.contentSpatialProgress) : 0
                        clip: true
                        opacity: root.isConnected ? panelAnim.panelOpacity : 1
                    }
                }
            }

            MouseArea {
                anchors.top: animatedWrapper.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                onClicked: root.closeRequested()
            }
        }
    }

    Behavior on contentSpatialProgress {
        NumberAnimation {
            duration: root.contentDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.contentCurve
        }
    }
}

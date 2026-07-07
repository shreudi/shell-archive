pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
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

    // --- Anchoring & Layout States ---
    property string _anchorSection: "right"
    readonly property bool _isRight: _anchorSection === "right"
    readonly property bool _isLeft: _anchorSection === "left"
    readonly property bool _isMiddle: _anchorSection === "middle"
    readonly property bool _isConnected: connectedMode
    readonly property int _bulge: Theming.radiusLg
    // Floating/waterdrop bars have rounded corners, requiring blobs on both sides
    readonly property bool _doubleBlobs: root._isConnected && (root._isMiddle || (barWindow && barWindow.isFloatingLayout))
    // Window width buffer for spring bounce or connection blobs
    readonly property int _effectiveOvershoot: _isConnected ? (_doubleBlobs ? root._bulge * 2 : root._bulge) : (root.overshootBuffer * 2)
    // X offset to prevent spring scaling from clipping against window edge
    readonly property int _contentX: _isConnected ? 0 : root.overshootBuffer
    // Anchor point for popup zoom animation
    readonly property int _transformOrigin: _isConnected ? (root._isRight ? Item.TopRight : (root._isLeft ? Item.TopLeft : Item.Top)) : Item.Center
    readonly property bool _isBarHugging: MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "hugging"

    // --- Connected Mode "Sliding Curtain" Animation ---
    // Height stretching progress and curves for connected mode curtain animation
    property real _contentSpatialProgress: 0
    property var _contentCurve: Theming.motionCurveDefaultEffects
    property int _contentDuration: Theming.motionDurationDefaultEffects

    // --- Wayland & Pre-Registration Guards ---
    // Defer map until bar completes reveal; pre-register to compile shaders early
    property bool _pendingBarReveal: false
    property bool _preRegDone: false

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        if (!barWindow || isOpen || _pendingBarReveal)
            return;

        if (contentWindow.visible) {
            Qt.callLater(_performOpen);
            return;
        }
        MatusOverlays.activePopups++;
        if (barWindow.effectiveAutoHide && barWindow.revealProgress < 1) {
            _pendingBarReveal = true;
            return;
        }
        // Defer mapping to next tick so click handler finishes before surface allocates
        Qt.callLater(_performOpen);
    }

    function _performOpen() {
        const screen = barWindow.screen;
        if (!screen)
            return;

        _anchorSection = barWindow.getSectionForWidget(toggleWidgetId);
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        var barW = barWindow.isFloatingLayout ? (barWindow.insetWidth * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow.isFloatingLayout ? ((barWindow.width - barW) / 2) : barWindow.frameInset;
        var marginSide = barLeft + Theming.barPadding;
        var flatSafeMargin = barLeft + (barWindow.isWaterdrop ? barWindow.barContentHeight / 2 : MatusConfig.barFlatRadius);
        contentWindow.WlrLayershell.margins.left = 0;
        contentWindow.WlrLayershell.margins.right = 0;
        if (root._anchorSection === "left")
            contentWindow.WlrLayershell.margins.left = (root._isConnected ? (barWindow.isFloatingLayout ? flatSafeMargin : barWindow.frameInset) : marginSide - root.overshootBuffer) - 20;
        else if (root._anchorSection === "right")
            contentWindow.WlrLayershell.margins.right = (root._isConnected ? (barWindow.isFloatingLayout ? flatSafeMargin : barWindow.frameInset) : marginSide - root.overshootBuffer) - 20;
        else if (root._anchorSection === "middle")
            contentWindow.WlrLayershell.margins.left = barWindow.getSectionAnchorX("middle", root.popupWidth, root._isConnected ? root._bulge : root.overshootBuffer) - 20;
        contentWindow.WlrLayershell.margins.top = root._isConnected ? barWindow.barBottomY : barWindow.barBottomY + Theming.barPadding - 20;
        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;
        Qt.callLater(function () {
            if (contentSlot.children.length > 0)
                contentSlot.children[0].forceActiveFocus();
            else
                contentHost.forceActiveFocus();
        });
    }

    // Briefly map/unmap at boot to pre-allocate Wayland surfaces and shaders
    function _preRegister() {
        if (_preRegDone)
            return;
        _preRegDone = true;
        bgWindow.visible = true;
        contentWindow.visible = true;
        Qt.callLater(function () {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    function close() {
        if (_pendingBarReveal) {
            _pendingBarReveal = false;
            MatusOverlays.activePopups--;
            return;
        }
        isOpen = false;
    }

    // --- Event Handlers & Connections ---
    function toggle() {
        if (_pendingBarReveal) {
            close();
            return;
        }
        isOpen ? close() : open();
    }

    Component.onCompleted: if (MatusOverlays.shellReady)
        _preRegister()

    onIsOpenChanged: {
        _contentDuration = isOpen ? Theming.motionDurationDefaultSpatial : Theming.motionDurationDefaultEffects;
        _contentCurve = isOpen ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects;
        _contentSpatialProgress = isOpen ? 1 : 0;
    }

    Connections {
        function onRevealProgressChanged() {
            if (root._pendingBarReveal && root.barWindow.revealProgress >= 1) {
                root._pendingBarReveal = false;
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

    // --- Standard Floating Animation ---
    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        spatialDuration: root._isConnected ? Theming.motionDurationDefaultEffects : Theming.motionDurationFastSpatial
        spatialCurve: root._isConnected ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
            MatusOverlays.activePopups--;
            root.closeFinished();
        }
    }

    // Scrim overlay window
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

    // Content window (+40px for shadow bounds)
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
        implicitWidth: root.popupWidth + root._effectiveOvershoot + 40
        implicitHeight: root.popupHeight + 40
        anchors.left: root._anchorSection === "left" || root._anchorSection === "middle"
        anchors.right: root._anchorSection === "right"
        anchors.top: true

        Item {
            id: contentHost

            width: root.popupWidth + root._effectiveOvershoot + 40
            height: root.popupHeight + 40
            focus: true
            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_Escape) {
                    root.closeRequested();
                    event.accepted = true;
                }
            }

            // Visual boundaries wrapper. Translates/scales when floating; curtain-slides when connected.
            Item {
                id: animatedWrapper

                x: root._contentX + 20
                y: root._isConnected ? 0 : panelAnim.panelOffsetY + 20
                width: root._isConnected ? root.popupWidth + (_doubleBlobs ? root._bulge * 2 : root._bulge) : root.popupWidth
                height: root._isConnected ? Math.max(0, root.contentHeight * root._contentSpatialProgress) : root.contentHeight
                opacity: root._isConnected ? 1 : panelAnim.panelOpacity
                scale: root._isConnected ? 1 : panelAnim.panelScale
                transformOrigin: root._transformOrigin
                layer.enabled: root._isConnected && panelAnim._animating
                layer.smooth: root._isConnected && panelAnim._animating

                // Flattens opaque backgrounds and shadows together to prevent shadow bleed
                Item {
                    id: panelBackground

                    anchors.fill: parent
                    opacity: MatusConfig.baseTransparency
                    layer.enabled: true
                    layer.smooth: true
                    layer.effect: MultiEffect {
                        shadowEnabled: !root._isConnected || !root._isBarHugging
                        shadowColor: Theming.shellShadowColor
                        shadowOpacity: Theming.shellShadowOpacity
                        shadowBlur: Theming.shellShadowBlur
                        shadowVerticalOffset: Theming.shellShadowOffsetY
                        shadowHorizontalOffset: Theming.shellShadowOffsetX
                    }

                    Rectangle {
                        id: contentRect

                        visible: !root._isConnected
                        anchors.fill: parent
                        radius: Theming.radiusLg
                        color: Theming.surfaceContainer
                    }

                    // Mask shapes (blobs + main body) flattened under the shadow layer
                    Item {
                        id: panelMaskShapes

                        visible: root._isConnected
                        anchors.fill: parent

                        ClippingRectangle {
                            // Overlap by 1px to fix FBO anti-aliasing seam
                            x: root._isConnected && (root._isRight || root._doubleBlobs) ? root._bulge - 1 : 0
                            y: 0
                            width: root.popupWidth + (root._isConnected && root._doubleBlobs ? 2 : (root._isConnected && (root._isRight || root._isLeft) ? 1 : 0))
                            height: parent.height
                            color: Theming.surface
                            topLeftRadius: root._isConnected && root._isBarHugging && root._isLeft ? Theming.radiusLg : 0
                            topRightRadius: root._isConnected && root._isBarHugging && root._isRight ? Theming.radiusLg : 0
                            bottomLeftRadius: root._isConnected ? (root._isLeft && root._isBarHugging ? 0 : Theming.radiusLg) : 0
                            bottomRightRadius: root._isConnected ? (root._isRight && root._isBarHugging ? 0 : Theming.radiusLg) : 0
                        }

                        RoundCorner {
                            visible: root._isConnected && (root._isRight || root._doubleBlobs)
                            x: 0
                            y: 0
                            implicitSize: root._bulge
                            corner: RoundCorner.CornerEnum.TopRight
                            color: Theming.surface
                        }

                        RoundCorner {
                            visible: root._isConnected && (root._isLeft || root._doubleBlobs)
                            x: root._isConnected && root._doubleBlobs ? root.popupWidth + root._bulge : root.popupWidth
                            y: 0
                            implicitSize: root._bulge
                            corner: RoundCorner.CornerEnum.TopLeft
                            color: Theming.surface
                        }
                    }
                }

                // Viewport curtain to clip content in connected mode
                Item {
                    id: contentClip

                    x: root._isConnected && (root._isRight || root._doubleBlobs) ? root._bulge : 0
                    y: 0
                    width: root.popupWidth
                    height: root._isConnected ? Math.max(0, root.contentHeight * root._contentSpatialProgress) : root.contentHeight
                    clip: root._isConnected

                    Item {
                        id: contentSlot

                        width: root.popupWidth
                        height: root.contentHeight
                        // Slides content upwards synchronously with curtain height to mimic sliding down
                        y: root._isConnected ? -root.contentHeight * (1 - root._contentSpatialProgress) : 0
                        clip: true
                        opacity: root._isConnected ? panelAnim.panelOpacity : 1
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

    Behavior on _contentSpatialProgress {
        NumberAnimation {
            duration: root._contentDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._contentCurve
        }
    }
}

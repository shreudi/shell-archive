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

    // API Properties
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
    // --- Internal Layout & Geometry ---
    // The section of the bar this overlay is currently anchored to ("left", "right", "middle")
    property string _anchorSection: "right"
    readonly property bool _isRight: _anchorSection === "right"
    readonly property bool _isLeft: _anchorSection === "left"
    readonly property bool _isMiddle: _anchorSection === "middle"
    // Connected mode triggers when the global setting is on AND we have a valid anchor.
    // In connected mode, the overlay merges visually with the bar edge instead of floating.
    readonly property bool _isConnected: connectedMode
    // The radius of the concave corner ("blob") that bridges the panel to the bar
    readonly property int _bulge: Theming.radiusLg
    // When the bar is flat (floating) or waterdrop, it doesn't touch the screen edges.
    // To prevent the panel from overlapping the bar's rounded corners, floating bars force double blobs.
    readonly property bool _doubleBlobs: root._isConnected && (root._isMiddle || (barWindow && barWindow._isFloatingLayout))
    // Buffer added to the invisible Wayland window width to allow spring scaling/bouncing.
    // In connected mode, this also provides the physical space required for the `_bulge` shapes.
    readonly property int _effectiveOvershoot: _isConnected ? (_doubleBlobs ? root._bulge * 2 : root._bulge) : (_overshootBuffer * 2)
    // X offset to shift the visual content away from the window edge, allowing scale bouncing without clipping
    readonly property int _contentX: _isConnected ? 0 : _overshootBuffer
    // The anchor point for standard scaling pop-in animations
    readonly property int _transformOrigin: _isConnected ? (root._isRight ? Item.TopRight : (root._isLeft ? Item.TopLeft : Item.Top)) : Item.Center
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    // Read MatusConfig directly to prevent property-tracking races before barWindow loads
    readonly property bool _isBarHugging: MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "hugging"
    // --- Connected Mode "Sliding Curtain" Animation ---
    // This drives the dynamic height stretching and internal content sliding when connected to the bar.
    // By animating height instead of translating the panel, the top corners remain glued to the bar
    // while the bottom edge and the content stretch downward with a physics spring.
    property real _contentSpatialProgress: 0
    property var _contentCurve: Theming.motionCurveDefaultEffects
    property int _contentDuration: Theming.motionDurationDefaultEffects
    // When true, activePopups has been incremented early to trigger bar reveal,
    // but the panel animation is held until the bar finishes revealing.
    property bool _pendingBarReveal: false
    // ponytail: pre-register guard — see _preRegister()
    property bool _preRegDone: false

    signal closeRequested
    signal closeFinished

    function open() {
        if (!barWindow || isOpen || _pendingBarReveal)
            return;

        // Mid-close reversal: panel is still animating closed, just reverse it
        if (contentWindow.visible) {
            Qt.callLater(_performOpen);
            return;
        }
        MatusOverlays.activePopups++;
        if (barWindow.effectiveAutoHide && barWindow.revealProgress < 1) {
            _pendingBarReveal = true;
            return;
        }
        // Defer window mapping to the next event-loop tick so the click event
        // (and its ripple animation) finishes processing before the scene graph
        // initializes the new surface. Synchronous mapping under
        // QSG_RENDER_LOOP=threaded blocks the GUI thread during FBO/shader
        // allocation, freezing the ripple and triggering duplicate press events.
        Qt.callLater(_performOpen);
    }

    function _performOpen() {
        const screen = barWindow.screen;
        if (!screen)
            return;

        _anchorSection = barWindow.getSectionForWidget(toggleWidgetId);
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        var barW = barWindow._isFloatingLayout ? (barWindow._insetWidth * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow._isFloatingLayout ? ((barWindow.width - barW) / 2) : barWindow._frameInset;
        var marginSide = barLeft + Theming.barPadding;
        // Flat/Waterdrop bars have rounded corners. The connection point must be inset past the corner radius.
        var flatSafeMargin = barLeft + (barWindow._isWaterdrop ? barWindow.barContentHeight / 2 : MatusConfig.barFlatRadius);
        contentWindow.WlrLayershell.margins.left = 0;
        contentWindow.WlrLayershell.margins.right = 0;
        if (root._anchorSection === "left")
            contentWindow.WlrLayershell.margins.left = (root._isConnected ? (barWindow._isFloatingLayout ? flatSafeMargin : barWindow._frameInset) : marginSide - root._overshootBuffer) - 20;
        else if (root._anchorSection === "right")
            contentWindow.WlrLayershell.margins.right = (root._isConnected ? (barWindow._isFloatingLayout ? flatSafeMargin : barWindow._frameInset) : marginSide - root._overshootBuffer) - 20;
        else if (root._anchorSection === "middle")
            contentWindow.WlrLayershell.margins.left = barWindow.getSectionAnchorX("middle", root.popupWidth, root._isConnected ? root._bulge : root._overshootBuffer) - 20;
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

    function close() {
        if (_pendingBarReveal) {
            _pendingBarReveal = false;
            MatusOverlays.activePopups--;
            return;
        }
        isOpen = false;
    }

    function toggle() {
        if (_pendingBarReveal) {
            close();
            return;
        }
        isOpen ? close() : open();
    }

    // ponytail: pre-register surfaces with the compositor at boot (forces
    // Wayland allocation so first toggle is lag-free), but defer it until
    // shellReady so the brief show/hide doesn't happen during the boot flash
    // window. _preRegDone guards against double-firing.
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

    Component.onCompleted: if (MatusOverlays.shellReady)
        _preRegister()
    onIsOpenChanged: {
        // Connected mode uses a spatial spring on open (for a bouncy stretch) and a linear effects curve on close
        _contentDuration = isOpen ? Theming.motionDurationDefaultSpatial : Theming.motionDurationDefaultEffects;
        _contentCurve = isOpen ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects;
        _contentSpatialProgress = isOpen ? 1 : 0;
    }

    // When pending bar reveal, complete the open once the bar is fully shown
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
    // Drives the scale + opacity + floating Y translation when connectedMode is disabled.
    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        // the actual panel uses spatial on non connected mode (popup)
        // and uses effects curve on connected mode because connected mode use seperate spatial animation for the height stretching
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

    // Content window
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
        implicitWidth: root.popupWidth + root._effectiveOvershoot + 40 // +40px to safely contain shadow bounds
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

            // The visual boundaries of the overlay.
            // When floating, it translates and scales.
            // When connected, it locks its Y position to 0 and acts as a sliding curtain by animating its height.
            Item {
                id: animatedWrapper

                // +20 offsets for the shadow padding in the window
                x: root._contentX + 20
                y: root._isConnected ? 0 : panelAnim.panelOffsetY + 20
                width: root._isConnected ? root.popupWidth + (_doubleBlobs ? root._bulge * 2 : root._bulge) : root.popupWidth
                height: root._isConnected ? Math.max(0, root.contentHeight * root._contentSpatialProgress) : root.contentHeight
                // Opacity is handled entirely by the contentSlot in connected mode
                opacity: root._isConnected ? 1 : panelAnim.panelOpacity
                scale: root._isConnected ? 1 : panelAnim.panelScale
                transformOrigin: root._transformOrigin
                layer.enabled: root._isConnected && panelAnim._animating
                layer.smooth: root._isConnected && panelAnim._animating

                // Wrapper to apply transparency safely after shadows
                // Flattens the opaque backgrounds + shadows so shadows don't bleed inwards
                // ponytail: follows ScreenFrameContent.qml parent shadow flattening pattern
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

                    // Standard floating panel background
                    Rectangle {
                        id: contentRect

                        visible: !root._isConnected
                        anchors.fill: parent
                        radius: Theming.radiusLg
                        color: Theming.surfaceContainer
                    }

                    // Connected panel background shapes (merged via layer flattening)
                    Item {
                        id: panelMaskShapes

                        visible: root._isConnected
                        anchors.fill: parent

                        // Main body of the connected panel
                        ClippingRectangle {
                            // Overlap the blobs by 1px to fix FBO anti-aliasing seam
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

                        // Left-side concave "blob" bridging the panel to the bar
                        RoundCorner {
                            visible: root._isConnected && (root._isRight || root._doubleBlobs)
                            x: 0
                            y: 0
                            implicitSize: root._bulge
                            corner: RoundCorner.CornerEnum.TopRight
                            color: Theming.surface
                        }

                        // Right-side concave "blob" bridging the panel to the bar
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

                // The actual payload widgets injected by modules
                // Separated from the panelBackground so the MultiEffect shadow doesn't distort text/icons.
                // contentClip bounds the payload to the growing curtain in connected mode so sliding
                // content never paints above the panel onto the bar. Floating mode is unaffected
                // (clip off, full height == original behavior).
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
                        // Slide the content upwards synchronously with the curtain height to mimic sliding down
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

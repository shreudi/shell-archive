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
    property Item anchorWidget: null
    property var barWindow: MatusOverlays.barContent
    property string toggleWidgetId: ""
    property bool isOpen: false
    property int popupWidth: 380
    property int popupHeight: 500
    property int contentHeight: 400
    property string windowNamespace: ""
    property string bgNamespace: ""
    property bool connectedMode: MatusConfig.connectedOverlay
    property alias contentRect: contentRect
    default property alias contentData: contentSlot.data

    // --- Anchoring & Layout State ---
    property string anchorSection: "right"
    readonly property bool isRight: anchorSection === "right"
    readonly property bool isLeft: anchorSection === "left"
    readonly property bool isMiddle: anchorSection === "middle"
    readonly property bool isConnected: connectedMode
    readonly property int roundedCornerRadius: Theming.radiusLg
    readonly property bool doubleRoundedCorners: root.isConnected && (root.anchorWidget !== null || root.isMiddle || (barWindow && barWindow.isFloatingLayout))
    readonly property int connectionPadding: isConnected ? (doubleRoundedCorners ? root.roundedCornerRadius * 2 : root.roundedCornerRadius) : 0
    readonly property int panelZoomOrigin: isConnected ? (root.anchorWidget !== null ? Item.Top : (root.isRight ? Item.TopRight : (root.isLeft ? Item.TopLeft : Item.Top))) : Item.Center
    readonly property bool isBarHugging: MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "hugging"
    readonly property int overshootBuffer: (root.isConnected && MatusConfig.animOvershootEnabled) ? Theming.panelOvershootBuffer : 0

    // --- Animation State ---
    property real contentSpatialProgress: 0
    property var contentCurve: Theming.motionCurveDefaultSpatial
    property var contentDuration: Theming.motionDurationDefaultSpatial
    property bool slideAnimating: false

    // --- Local State ---
    readonly property int contentX: 0
    property bool pendingBarReveal: false
    property bool preRegDone: false

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        if (!barWindow || isOpen || pendingBarReveal)
            return;

        if (contentWindow.visible) {
            Qt.callLater(performOpen);
            return;
        }
        MatusOverlays.activePopups++;
        if (barWindow.effectiveAutoHide && barWindow.revealProgress < 1) {
            pendingBarReveal = true;
            return;
        }
        Qt.callLater(performOpen);
    }

    function performOpen() {
        const screen = barWindow.screen;
        if (!screen)
            return;

        if (root.anchorWidget === null && toggleWidgetId !== "") {
            anchorSection = barWindow.getSectionForWidget(toggleWidgetId);
        }
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        var barW = barWindow.isFloatingLayout ? (barWindow.insetWidth * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow.isFloatingLayout ? ((barWindow.width - barW) / 2) : barWindow.frameInset;
        var marginSide = barLeft + Theming.barPadding;
        var flatSafeMargin = barLeft + (barWindow.isWaterdrop ? barWindow.barContentHeight / 2 : MatusConfig.barFlatRadius);

        contentWindow.WlrLayershell.margins.left = 0;
        contentWindow.WlrLayershell.margins.right = 0;

        if (root.anchorWidget !== null && anchorWidget.QsWindow) {
            var pos = anchorWidget.QsWindow.mapFromItem(anchorWidget, 0, 0);
            var widgetCenterX = pos.x + anchorWidget.width / 2;
            var centerOffset = 20 + (root.isConnected ? root.roundedCornerRadius : 0) + root.popupWidth / 2;
            var calculatedLeft = widgetCenterX - centerOffset;
            var limitLeft = root.isConnected ? (barWindow.isFloatingLayout ? flatSafeMargin : barWindow.frameInset) : marginSide - root.overshootBuffer;
            calculatedLeft = Math.max(limitLeft - 20, Math.min(calculatedLeft, screen.width - limitLeft - 20 - root.popupWidth - root.connectionPadding));
            contentWindow.WlrLayershell.margins.left = Math.round(calculatedLeft) | 0;
        } else {
            if (root.anchorSection === "left")
                contentWindow.WlrLayershell.margins.left = Math.round((root.isConnected ? (barWindow.isFloatingLayout ? flatSafeMargin : barWindow.frameInset) : marginSide - root.overshootBuffer) - 20) | 0;
            else if (root.anchorSection === "right")
                contentWindow.WlrLayershell.margins.right = Math.round((root.isConnected ? (barWindow.isFloatingLayout ? flatSafeMargin : barWindow.frameInset) : marginSide - root.overshootBuffer) - 20) | 0;
            else if (root.anchorSection === "middle")
                contentWindow.WlrLayershell.margins.left = Math.round(barWindow.getSectionAnchorX("middle", root.popupWidth, root.isConnected ? root.roundedCornerRadius : root.overshootBuffer) - 20) | 0;
        }

        contentWindow.WlrLayershell.margins.top = Math.round(root.isConnected ? barWindow.barBottomY : barWindow.barBottomY + Theming.barPadding - 20) | 0;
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

    function preRegister() {
        if (preRegDone || !barWindow)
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

    Component.onCompleted: {
        if (MatusOverlays.shellReady)
            preRegister();
    }

    onIsOpenChanged: {
        slideAnimating = true;
        contentSpatialProgress = isOpen ? 1 : 0;
    }

    Connections {
        function onRevealProgressChanged() {
            if (root.pendingBarReveal && root.barWindow.revealProgress >= 1) {
                root.pendingBarReveal = false;
                root.performOpen();
            }
        }

        target: root.barWindow
        ignoreUnknownSignals: true
    }

    Connections {
        function onShellReadyChanged() {
            if (MatusOverlays.shellReady)
                root.preRegister();
        }

        target: MatusOverlays
    }

    // --- Child Objects ---
    // Scrim overlay window — full-screen click-catcher behind the panel. Avoids
    // HyprlandFocusGrab entirely (the grab is cleared instantly on Hyprland 0.56.2
    // due to a LayerSurface onMap accepts() mismatch). keyboardFocus stays None so
    // it never triggers focus restoration on unmap.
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
        // ef2850f guard: never take keyboard focus on an empty workspace. Releasing
        // OnDemand focus on unmap triggers Hyprland's focus restoration → MRU fallback
        // → special workspace reopens (gotcha #12). No focus taken → nothing to
        // restore → no MRU. The bgWindow scrim handles click-outside dismissal.
        WlrLayershell.keyboardFocus: {
            if (!contentWindow.visible)
                return WlrKeyboardFocus.None;

            if (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.toplevels.values.length === 0)
                return WlrKeyboardFocus.None;

            return WlrKeyboardFocus.OnDemand;
        }
        implicitWidth: root.popupWidth + root.connectionPadding + 40
        implicitHeight: root.popupHeight + 40
        anchors.left: root.anchorWidget !== null || root.anchorSection === "left" || root.anchorSection === "middle"
        anchors.right: root.anchorWidget === null && root.anchorSection === "right"
        anchors.top: true

        Item {
            id: contentHost

            width: root.popupWidth + root.connectionPadding + 40
            height: root.popupHeight + 40
            focus: true
            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_Escape) {
                    root.closeRequested();
                    event.accepted = true;
                }
            }

            // Curtain slide container
            Item {
                id: animatedWrapper

                x: root.contentX + 20
                y: root.isConnected ? 0 : 20
                width: root.popupWidth + root.connectionPadding
                height: Math.max(0, root.contentHeight * root.contentSpatialProgress)
                scale: 1
                transformOrigin: root.panelZoomOrigin
                layer.enabled: root.slideAnimating
                layer.smooth: root.slideAnimating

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

                    // Mask shapes flattened under the shadow layer.
                    Item {
                        id: panelMaskShapes

                        visible: root.isConnected
                        anchors.fill: parent

                        ClippingRectangle {
                            x: (root.isRight || root.doubleRoundedCorners) ? root.roundedCornerRadius - 1 : 0
                            y: 0
                            width: root.popupWidth + (root.doubleRoundedCorners ? 2 : ((root.isRight || root.isLeft) ? 1 : 0))
                            height: parent.height
                            color: Theming.surface
                            topLeftRadius: root.isBarHugging && root.isLeft ? Theming.radiusLg : 0
                            topRightRadius: root.isBarHugging && root.isRight ? Theming.radiusLg : 0
                            bottomLeftRadius: (root.isLeft && root.isBarHugging) ? 0 : Theming.radiusLg
                            bottomRightRadius: (root.isRight && root.isBarHugging) ? 0 : Theming.radiusLg
                        }

                        RoundCorner {
                            visible: root.isRight || root.doubleRoundedCorners
                            x: 0
                            y: 0
                            implicitSize: root.roundedCornerRadius
                            corner: RoundCorner.CornerEnum.TopRight
                            color: Theming.surface
                        }

                        RoundCorner {
                            visible: root.isLeft || root.doubleRoundedCorners
                            x: root.doubleRoundedCorners ? root.popupWidth + root.roundedCornerRadius : root.popupWidth
                            y: 0
                            implicitSize: root.roundedCornerRadius
                            corner: RoundCorner.CornerEnum.TopLeft
                            color: Theming.surface
                        }
                    }
                }

                // Viewport clip: reveals content as curtain grows
                Item {
                    id: contentClip

                    x: root.isConnected && (root.isRight || root.doubleRoundedCorners) ? root.roundedCornerRadius : 0
                    y: 0
                    width: root.popupWidth
                    height: Math.max(0, root.contentHeight * root.contentSpatialProgress)
                    clip: true

                    Item {
                        id: contentSlot

                        width: root.popupWidth
                        height: root.contentHeight
                        y: -root.contentHeight * (1 - root.contentSpatialProgress)
                        clip: true
                        opacity: root.isOpen ? 1 : root.contentSpatialProgress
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
            onRunningChanged: {
                if (!running) {
                    root.slideAnimating = false;
                    if (!root.isOpen) {
                        contentWindow.visible = false;
                        bgWindow.visible = false;
                        MatusOverlays.activePopups--;
                        root.closeFinished();
                    }
                }
            }
        }
    }
}

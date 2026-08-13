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
    readonly property bool doubleRoundedCorners: root.isConnected && (root.anchorWidget !== null || root.isMiddle || (barWindow && !barWindow.isHugging))
    readonly property int connectionPadding: isConnected ? (doubleRoundedCorners ? root.roundedCornerRadius * 2 : root.roundedCornerRadius) : 0
    readonly property int panelZoomOrigin: isConnected ? (root.anchorWidget !== null ? Item.Top : (root.isRight ? Item.TopRight : (root.isLeft ? Item.TopLeft : Item.Top))) : Item.Center
    readonly property bool isBarHugging: MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "hugging"
    readonly property int overshootBuffer: (root.isConnected && MatusConfig.animOvershootEnabled) ? Theming.panelOvershootBuffer : 0

    // --- Animation State ---
    property real contentSpatialProgress: 0
    property var contentCurve: Theming.motionCurveDefaultSpatial
    property var contentDuration: Theming.motionDurationDefaultSpatial
    property bool isSlideAnimating: false

    // --- Local State ---
    readonly property int contentX: 0
    property bool isPendingBarReveal: false
    property bool isPreRegistered: false

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        if (!barWindow || isOpen || isPendingBarReveal)
            return;

        MatusOverlays.activePopups++;

        if (contentWindow.visible) {
            Qt.callLater(performOpen);
            return;
        }

        if (barWindow.effectiveAutoHide && barWindow.revealProgress < 1) {
            isPendingBarReveal = true;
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

        const effectiveBarWidth = !barWindow.isHugging ? (barWindow.insetWidth * MatusConfig.barWidth / 100) : barWindow.width;
        const barLeftOffset = !barWindow.isHugging ? ((barWindow.width - effectiveBarWidth) / 2) : barWindow.frameInset;
        const sideMargin = barLeftOffset + Theming.barPadding;
        const safeFloatMargin = barLeftOffset + (barWindow.isWaterdrop ? barWindow.barContentHeight / 2 : MatusConfig.barFloatRadius);

        const defaultConnectedMargin = !barWindow.isHugging ? safeFloatMargin : barWindow.frameInset;
        const targetMargin = root.isConnected ? defaultConnectedMargin : (sideMargin - root.overshootBuffer);

        let targetX = 0;
        if (root.anchorWidget !== null && anchorWidget.QsWindow) {
            const pos = anchorWidget.QsWindow.mapFromItem(anchorWidget, 0, 0);
            const widgetCenterX = pos.x + anchorWidget.width / 2;
            const centerOffset = 20 + (root.isConnected ? root.roundedCornerRadius : 0) + root.popupWidth / 2;

            let calculatedLeft = widgetCenterX - centerOffset;
            const limitLeft = targetMargin;

            targetX = Math.max(limitLeft - 20, Math.min(calculatedLeft, screen.width - limitLeft - 20 - root.popupWidth - root.connectionPadding));
        } else {
            if (root.anchorSection === "left") {
                targetX = targetMargin - 20;
            } else if (root.anchorSection === "right") {
                targetX = screen.width - (root.popupWidth + root.connectionPadding + 40) - (targetMargin - 20);
            } else if (root.anchorSection === "middle") {
                const middleAnchor = barWindow.getSectionAnchorX("middle", root.popupWidth, root.isConnected ? root.roundedCornerRadius : root.overshootBuffer);
                targetX = middleAnchor - 20;
            }
        }

        contentWindow.x = Math.round(targetX);
        contentWindow.y = Math.round(root.isConnected ? barWindow.barBottomY : (barWindow.barBottomY + Theming.barPadding - 20));

        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;

        Qt.callLater(() => {
            if (contentSlot.children.length > 0)
                contentSlot.children[0].forceActiveFocus();
            else
                contentHost.forceActiveFocus();
        });
    }

    function preRegister() {
        if (isPreRegistered || !barWindow)
            return;

        isPreRegistered = true;
        bgWindow.visible = true;
        contentWindow.visible = true;

        Qt.callLater(() => {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    function close() {
        if (isPendingBarReveal) {
            isPendingBarReveal = false;
            MatusOverlays.activePopups--;
            return;
        }
        isOpen = false;
    }

    function toggle() {
        if (isPendingBarReveal) {
            close();
            return;
        }
        isOpen ? close() : open();
    }

    anchors.fill: parent

    Component.onCompleted: {
        if (MatusOverlays.shellReady)
            preRegister();
    }

    onIsOpenChanged: {
        isSlideAnimating = true;
        contentSpatialProgress = isOpen ? 1 : 0;
    }

    Connections {
        function onRevealProgressChanged() {
            if (root.isPendingBarReveal && root.barWindow.revealProgress >= 1) {
                root.isPendingBarReveal = false;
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

    // Background scrim: for click-outside catcher
    Item {
        id: bgWindow

        visible: false
        anchors.fill: parent
        anchors.topMargin: barWindow ? barWindow.barBottomY : 0

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    Item {
        id: contentWindow

        visible: false
        width: root.popupWidth + root.connectionPadding + 40
        height: root.popupHeight + 40

        Item {
            id: contentHost

            width: root.popupWidth + root.connectionPadding + 40
            height: root.popupHeight + 40
            focus: true

            Keys.onEscapePressed: event => {
                root.closeRequested();
                event.accepted = true;
            }

            Item {
                id: animatedWrapper

                x: root.contentX + 20
                y: root.isConnected ? 0 : 20
                width: root.popupWidth + root.connectionPadding
                height: Math.max(0, root.contentHeight * root.contentSpatialProgress)
                scale: 1
                transformOrigin: root.panelZoomOrigin

                // ONLY enable the FBO during animation if we are in connected mode.
                // This preserves the shadow in floating mode, but also clips the rounded corner on close.
                layer.enabled: root.isSlideAnimating && root.isConnected
                layer.smooth: root.isSlideAnimating && root.isConnected

                // Consume clicks inside the card and return focus to the wrapper.
                MouseArea {
                    anchors.fill: parent
                    onClicked: function (event) {
                        contentHost.forceActiveFocus();
                        event.accepted = true;
                    }
                }

                Item {
                    id: panelBackground

                    anchors.fill: parent
                    opacity: MatusConfig.baseTransparency
                    layer.enabled: true
                    layer.smooth: true
                    layer.effect: MultiEffect {
                        shadowEnabled: !root.isConnected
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
                    root.isSlideAnimating = false;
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

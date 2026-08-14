pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

// Bar popout host: renders bar-widget panels (CC, notifications, media, etc.)
// anchored under the bar, inside the unified shell surface. Two-part rendering:
// the interactive CONTENT lives here (instantiated by each panel module), while
// the connected-mode BACKGROUND (blur surface, corner blobs, tuck seams) is
// rendered by MatusBarPopoutBackground inside ShellBackgrounds so it shares the
// unified background layer — the two communicate through MatusOverlays.activeOverlay
// and the bgX/bgY/bgWidth/bgHeight geometry contract below.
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
    property bool connectedMode: MatusConfig.connectedOverlay
    property bool fastOpen: false
    property alias contentRect: contentRect
    default property alias contentData: contentSlot.data

    // --- Anchoring & Layout State ---
    property string anchorSection: "right"
    readonly property bool isRight: root.anchorWidget === null && anchorSection === "right"
    readonly property bool isLeft: root.anchorWidget === null && anchorSection === "left"
    readonly property bool isMiddle: root.anchorWidget !== null || anchorSection === "middle"
    readonly property bool isConnected: connectedMode
    readonly property int roundedCornerRadius: Theming.radiusBulge
    readonly property bool doubleRoundedCorners: root.isConnected && (root.anchorWidget !== null || root.isMiddle || (barWindow && !barWindow.isHugging))
    readonly property int connectionPadding: isConnected ? (doubleRoundedCorners ? root.roundedCornerRadius * 2 : root.roundedCornerRadius) : 0
    readonly property int panelZoomOrigin: isConnected ? (root.anchorWidget !== null ? Item.Top : (root.isRight ? Item.TopRight : (root.isLeft ? Item.TopLeft : Item.Top))) : Item.Center
    readonly property bool isBarHugging: MatusConfig.barMode === "connected" && MatusConfig.barConnectedShape === "hugging"
    readonly property bool hasBottomCorner: isBarHugging && isConnected && (isRight || isLeft)
    readonly property int bottomCornerSize: hasBottomCorner ? roundedCornerRadius : 0
    // Frame tuck: exact-edge adjacency leaves both AA'd edges at ~50% coverage — at
    // fractional display scales the shared boundary lands mid-device-pixel and shows
    // a gap (popup looks "not connected" to the bar/frame).
    // in the same FBO fully covers the seam (same trick as the dock's `barInset - 1`
    // overlap in ScreenFrameContent).
    readonly property bool tuckLeft: hasBottomCorner && isLeft
    readonly property bool tuckRight: hasBottomCorner && isRight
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

    // --- Background Geometry (exposed for unified shellBackground) ---
    // Connected mode applies the 1px tuck: bg slides under the bar's bottom edge
    // and, for hugging side sections, under the frame ring's inner edge.
    readonly property real bgX: contentWindow.x + 20 - (tuckLeft ? 1 : 0)
    readonly property real bgY: contentWindow.y + (isConnected ? -1 : 20)
    readonly property real bgWidth: popupWidth + connectionPadding + ((tuckLeft || tuckRight) ? 1 : 0)
    readonly property real bgHeight: Math.max(0, (contentHeight + bottomCornerSize) * contentSpatialProgress) + (isConnected ? 1 : 0)

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        if (!barWindow || isOpen || isPendingBarReveal)
            return;

        // Only increment on a real closed→open
        // transition, which is when contentWindow.visible is false.
        if (contentWindow.visible) {
            Qt.callLater(performOpen);
            return;
        }

        MatusOverlays.activePopups++;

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
        if (isOpen) {
            // Small panels (tray popup, power profile) use faster duration open
            root.contentCurve = Theming.motionCurveDefaultSpatial;
            root.contentDuration = root.fastOpen ? Theming.motionDurationFastSpatial : Theming.motionDurationDefaultSpatial;
            root.contentSpatialProgress = 1;
            // Mutual exclusion: only one overlay open at a time. The outgoing
            // overlay animates closed while this one opens.
            if (MatusOverlays.activeOverlay && MatusOverlays.activeOverlay !== root)
                MatusOverlays.activeOverlay.close();
            MatusOverlays.activeOverlay = root;
        } else {
            // Close is faster
            root.contentCurve = Theming.motionCurveDefaultSpatial;
            root.contentDuration = Theming.motionDurationFastSpatial;
            root.contentSpatialProgress = 0;
        }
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

                // Consume clicks inside the card and return focus to the wrapper.
                MouseArea {
                    anchors.fill: parent
                    onClicked: function (event) {
                        contentHost.forceActiveFocus();
                        event.accepted = true;
                    }
                }

                Item {
                    id: contentRect

                    visible: false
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
                        if (MatusOverlays.activeOverlay === root) {
                            MatusOverlays.activeOverlay = null;
                        }
                        root.closeFinished();
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import qs.Core
import qs.Components.Overlays
import qs.Components.Visual

PanelWindow {
    id: rootWindow

    property var trayItemWidget: null
    property bool popupOpen: false
    property var trayItemData: null
    readonly property bool _connected: MatusConfig.connectedOverlay
    readonly property int _bulge: Theming.radiusLg
    // Sliding curtain animation (connected mode) — same method as MatusAnchoredOverlay
    property real _contentSpatialProgress: 0
    property var _contentCurve: Theming.motionCurveDefaultEffects
    property int _contentDuration: Theming.motionDurationDefaultEffects
    // Tracks whether activePopups has been incremented but not yet decremented.
    // Prevents leak when popupOpen toggles true→false→true during close animation
    // (closeFinished never fires for the interrupted close, so the decrement is skipped).
    // Mirrors MatusAnchoredOverlay.open() mid-close guard.
    property bool _popupCounted: false
    // Saved workspace before popup open — prevents Hyprland from reopening a
    // hidden special workspace when keyboardFocus transitions OnDemand→None.
    property var savedWs: null

    signal closeRequested
    signal closeFinished

    onPopupOpenChanged: {
        if (popupOpen) {
            savedWs = Hyprland.focusedWorkspace ? { id: Hyprland.focusedWorkspace.id, name: Hyprland.focusedWorkspace.name } : null;
            // Skip increment on mid-close reversal — the interrupted close's
            // onCloseFinished won't fire, so activePopups is already counted.
            if (!_popupCounted)
                MatusOverlays.activePopups++;
            _popupCounted = true;
            _contentCurve = Theming.motionCurveDefaultSpatial;
            _contentDuration = Theming.motionDurationDefaultSpatial;
            _contentSpatialProgress = 1;
        } else {
            _contentCurve = Theming.motionCurveDefaultEffects;
            _contentDuration = Theming.motionDurationDefaultEffects;
            _contentSpatialProgress = 0;
        }
    }

    visible: true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:traymenu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: {
        if (!rootWindow.popupOpen)
            return WlrKeyboardFocus.None;

        if (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.toplevels.values.length === 0)
            return WlrKeyboardFocus.None;

        return WlrKeyboardFocus.OnDemand;
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Component.onDestruction: {
        // ponytail: clean up activePopups if the app is killed while menu is open
        if (_popupCounted) {
            MatusOverlays.activePopups--;
        }
    }

    Behavior on _contentSpatialProgress {
        NumberAnimation {
            duration: rootWindow._contentDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: rootWindow._contentCurve
        }
    }

    Binding {
        target: rootWindow
        property: "screen"
        value: rootWindow.trayItemWidget && rootWindow.trayItemWidget.QsWindow ? rootWindow.trayItemWidget.QsWindow.screen : undefined
        when: rootWindow.trayItemWidget != null && rootWindow.trayItemWidget.QsWindow != null && rootWindow.trayItemWidget.QsWindow.screen != null
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: rootWindow.popupOpen
        // Connected mode bypasses panelAnim's visual outputs (opacity/scale/offsetY);
        // the curtain drives the visual. panelAnim still handles close lifecycle.
        spatialDuration: rootWindow._connected ? Theming.motionDurationDefaultEffects : Theming.motionDurationFastSpatial
        spatialCurve: rootWindow._connected ? Theming.motionCurveDefaultEffects : Theming.motionCurveDefaultSpatial
        onCloseFinished: {
            if (_popupCounted)
                MatusOverlays.activePopups--;
            _popupCounted = false;
            // Keyboard focus release can cause Hyprland to reopen a hidden
            // special workspace. Refocus the pre-popup workspace.
            var ws = rootWindow.savedWs;
            Qt.callLater(function () {
                if (ws && ws.id > 0 && Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id < 0)
                    Hyprland.dispatch("workspace " + ws.name);
            });
            rootWindow.closeFinished();
        }
    }

    // Click outside to dismiss the menu
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: {
            rootWindow.closeRequested();
        }
    }

    Item {
        id: menuBackground

        transformOrigin: Item.Top
        opacity: rootWindow._connected ? 1 : panelAnim.panelOpacity
        scale: rootWindow._connected ? 1 : panelAnim.panelScale
        implicitWidth: menuContent.implicitWidth + (rootWindow._connected ? 2 * rootWindow._bulge : 0)
        implicitHeight: menuContent.implicitHeight
        focus: true
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                rootWindow.closeRequested();
                event.accepted = true;
            }
        }
        Component.onCompleted: forceActiveFocus()
        width: implicitWidth
        height: rootWindow._connected ? Math.max(0, implicitHeight * rootWindow._contentSpatialProgress) : implicitHeight
        // During connected animation, render to an FBO clipped to the growing height.
        // This is what progressively reveals the blobs — same pattern as MatusAnchoredOverlay's
        // animatedWrapper.layer.enabled. Disabled outside animation for performance.
        layer.enabled: rootWindow._connected && panelAnim._animating
        layer.smooth: rootWindow._connected && panelAnim._animating
        x: {
            var widget = rootWindow.trayItemWidget;
            if (!widget || !widget.QsWindow || !rootWindow.screen)
                return 0;

            var pos = widget.QsWindow.mapFromItem(widget, 0, 0);
            var calculatedX = pos.x + (widget.width - implicitWidth) / 2;
            return Math.max(Theming.spacingSm, Math.min(calculatedX, rootWindow.screen.width - implicitWidth - Theming.spacingSm));
        }
        y: {
            var widget = rootWindow.trayItemWidget;
            if (!widget || !widget.QsWindow || !rootWindow.screen)
                return 0;

            var pos = widget.QsWindow.mapFromItem(widget, 0, widget.height);
            var barBottomY = MatusOverlays.barContent ? MatusOverlays.barContent.barBottomY : (Theming.barHeight + Theming.barPadding);
            var gap = rootWindow._connected ? 0 : Theming.barPadding;
            var calculatedY = barBottomY + gap;
            if (calculatedY + implicitHeight > rootWindow.screen.height - Theming.spacingSm && pos.y > rootWindow.screen.height / 2)
                return pos.y - implicitHeight - Theming.spacingSm - (rootWindow._connected ? 0 : panelAnim.panelOffsetY);

            return calculatedY + (rootWindow._connected ? 0 : panelAnim.panelOffsetY);
        }

        // Popup mode background
        Rectangle {
            visible: !rootWindow._connected
            anchors.fill: parent
            radius: Theming.radius
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.baseTransparency)
        }

        // Connected mode background — shadow-flattened panel with double blobs.
        // Mirrors MatusAnchoredOverlay's panelBackground + panelMaskShapes pattern.
        Item {
            id: panelBackground

            visible: rootWindow._connected
            anchors.fill: parent
            opacity: MatusConfig.baseTransparency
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

            // Main body — flat square top, rounded bottom
            ClippingRectangle {
                // 1px AA seam overlap with blobs on each side
                x: rootWindow._bulge - 1
                y: 0
                width: menuContent.implicitWidth + 2
                height: parent.height
                color: Theming.surface
                topLeftRadius: 0
                topRightRadius: 0
                bottomLeftRadius: Theming.radiusLg
                bottomRightRadius: Theming.radiusLg
            }

            // Left-side concave blob bridging panel to bar
            RoundCorner {
                x: 0
                y: 0
                implicitSize: rootWindow._bulge
                corner: RoundCorner.CornerEnum.TopRight
                color: Theming.surface
            }

            // Right-side concave blob bridging panel to bar
            RoundCorner {
                x: menuContent.implicitWidth + rootWindow._bulge
                y: 0
                implicitSize: rootWindow._bulge
                corner: RoundCorner.CornerEnum.TopLeft
                color: Theming.surface
            }
        }

        // Content — clipped + sliding in connected mode (curtain reveal)
        Item {
            id: contentClip

            x: rootWindow._connected ? rootWindow._bulge : 0
            width: menuContent.implicitWidth
            height: parent.height
            clip: rootWindow._connected

            SystemTrayItemMenu {
                id: menuContent

                y: rootWindow._connected ? -menuBackground.implicitHeight * (1 - rootWindow._contentSpatialProgress) : 0
                opacity: rootWindow._connected ? panelAnim.panelOpacity : 1
                disableHeightAnimation: rootWindow._connected && panelAnim._animating
                menuHandle: rootWindow.trayItemData ? rootWindow.trayItemData.menu : null
                trayTitle: rootWindow.trayItemData ? rootWindow.trayItemData.title : ""
                trayIcon: rootWindow.trayItemData ? rootWindow.trayItemData.icon : ""
                onTriggered: {
                    rootWindow.closeRequested();
                }
            }
        }
    }
}

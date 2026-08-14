import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services

PanelWindow {
    id: root

    // Right-anchored popup toast container with swipe-buffer geometry and input-masked ListView

    // --- Public API ---
    required property var barWindow
    readonly property int popupWidth: 380

    // --- Swipe Geometry ---
    readonly property int overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property int leftSwipeBuffer: Math.max(overshootBuffer * 4, popupWidth)
    readonly property int rightSwipeBuffer: overshootBuffer

    // --- Bar-Aware Positioning ---
    // The surface stays pinned at the hidden margin (top edge, below the frame ring when
    // it stays visible) — animating WlrLayershell margins resizes the surface every frame
    // and stutters. Instead the ListView slides inside the window by the reveal offset,
    // riding BarContent's revealProgress Behavior so toasts track the bar for free.
    readonly property real hiddenTopMargin: Theming.barPadding
        + ((barWindow && barWindow.frameInset > 0 && !barWindow.fullscreen) ? barWindow.frameInset : 0)
    readonly property real shownTopMargin: barWindow ? barWindow.barBottomY + Theming.barPadding : 0

    WlrLayershell.namespace: "matushell:notifpopup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "red" //debug
    // Surface stays alive (preloaded via LazyLoader in UnifiedShellOverlays); only visibility
    // flips with popup count. Avoids Wayland surface create/destroy thrash on frequent notifies.
    visible: MatusNotificationService.popups.length > 0
    screen: barWindow ? barWindow.screen : null
    implicitWidth: popupWidth + leftSwipeBuffer + rightSwipeBuffer
    implicitHeight: screen ? Math.round(screen.height - root.hiddenTopMargin) : 800
    mask: Region {
        x: root.leftSwipeBuffer
        y: Math.round(popupListView.y)
        width: root.popupWidth
        height: popupListView.contentHeight
    }

    anchors {
        top: true
        right: true
    }

    WlrLayershell.margins {
        top: Math.round(root.hiddenTopMargin)
        right: (barWindow ? barWindow.frameInset : 0) + Theming.barPadding - rightSwipeBuffer
    }

    // Scrollable popup stack — non-interactive (each popup handles its own gestures)
    ListView {
        id: popupListView

        // Slides below the revealed bar; retracts to the top edge when the bar hides
        y: (root.shownTopMargin - root.hiddenTopMargin) * (root.barWindow ? root.barWindow.revealProgress : 1)
        width: parent.width
        height: contentHeight
        spacing: Theming.spacing
        interactive: false

        model: ScriptModel {
            objectProp: "notifId"
            values: MatusNotificationService.popups
        }

        delegate: NotificationPopupCard {
            onDismissRequested: {
                if (notifData)
                    MatusNotificationService.dismissPopup(notifData);
            }
        }

        displaced: Transition {
            NumberAnimation {
                property: "y"
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }
    }
}

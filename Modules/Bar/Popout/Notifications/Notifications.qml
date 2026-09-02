import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services

// Right-anchored popup toast container with swipe-buffer geometry and input-masked ListView
PanelWindow {
    id: root

    // --- Public API ---
    required property var bar
    readonly property int popupWidth: 380

    // --- Swipe Geometry ---
    readonly property int overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property int leftSwipeBuffer: Math.max(overshootBuffer * 4, popupWidth)
    readonly property int rightSwipeBuffer: overshootBuffer
    readonly property int topSwipeBuffer: overshootBuffer

    // --- Bar-Aware Positioning ---
    // The surface stays pinned with overshoots
    // The popup move aware with the bar position
    readonly property real hiddenTopMargin: Theming.barPadding + ((bar && bar.frameInset > 0 && !bar.fullscreen) ? bar.frameInset : 0)
    readonly property real shownTopMargin: bar ? bar.barBottomY + Theming.barPadding : 0

    WlrLayershell.namespace: "matushell:notifpopup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    // Surface stays alive (preloaded via LazyLoader in ShellOverlays); only visibility
    // flips with popup count. Avoids Wayland surface create/destroy thrash on frequent notifies.
    visible: MatusNotificationService.popups.length > 0
    screen: bar ? bar.screen : null
    implicitWidth: popupWidth + leftSwipeBuffer + rightSwipeBuffer
    implicitHeight: screen ? Math.round(screen.height - root.hiddenTopMargin + root.topSwipeBuffer) : 800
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
        top: Math.round(root.hiddenTopMargin - root.topSwipeBuffer)
        right: (bar ? bar.frameInset : 0) + Theming.barPadding - rightSwipeBuffer
    }

    // Hover sink — gotchas §14: toast delegates materializing under a stationary
    // cursor poison the pointer velocity tracker unless every hover pass in this
    // window finds a hoverable leaf. Declared before the ListView so it sits
    // below the cards. Hover-only; never consumes clicks.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    // Scrollable popup stack — non-interactive (each popup handles its own gestures)
    ListView {
        id: popupListView

        // Slides below the revealed bar; retracts to the top edge when the bar hides.
        // topSwipeBuffer compensates for the offscreen window headroom above.
        y: root.topSwipeBuffer + (root.shownTopMargin - root.hiddenTopMargin) * (root.bar ? root.bar.revealProgress : 1)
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

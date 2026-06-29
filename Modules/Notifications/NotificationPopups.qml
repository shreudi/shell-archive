import qs.Core
import qs.Services
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    required property var barWindow
    readonly property int popupWidth: 380
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property int _leftSwipeBuffer: Math.max(_overshootBuffer * 4, popupWidth)
    readonly property int _rightSwipeBuffer: _overshootBuffer

    WlrLayershell.namespace: "matushell:notifpopup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    visible: MatusNotificationService.popups.length > 0
    screen: barWindow ? barWindow.screen : null
    implicitWidth: popupWidth + _leftSwipeBuffer + _rightSwipeBuffer
    implicitHeight: screen ? screen.height - WlrLayershell.margins.top : 800
    mask: Region {
        x: root._leftSwipeBuffer
        y: 0
        width: root.popupWidth
        height: popupListView.contentHeight
    }

    anchors {
        top: true
        right: true
    }

    WlrLayershell.margins {
        top: barWindow ? (barWindow.barBottomY + Theming.barPadding) : 0
        right: {
            if (!barWindow)
                return 0;

            // Flat bar: content is centered at barWidth% of the inset width, so the
            // right margin is the distance from the screen edge to the right content edge.
            // Waterdrop intentionally falls through to the full-width (connected) formula.
            if (barWindow._isFlat) {
                const contentW = barWindow._insetWidth * (MatusConfig.barWidth / 100) - 2 * Theming.barPadding;
                return (barWindow.width - contentW) / 2 - _rightSwipeBuffer;
            }
            return barWindow._frameInset + Theming.barPadding - _rightSwipeBuffer;
        }
    }

    ListView {
        id: popupListView

        width: parent.width
        height: contentHeight
        spacing: Theming.spacing
        interactive: false

        model: ScriptModel {
            objectProp: "notifId"
            values: MatusNotificationService.popups
        }

        delegate: NotificationPopup {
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

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services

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
            var barW = barWindow._isFlat ? (barWindow.width * MatusConfig.barWidth / 100) : barWindow.width;
            var barLeft = barWindow._isFlat ? ((barWindow.width - barW) / 2) : 0;
            return barLeft + Theming.barPadding - _rightSwipeBuffer;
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
            notifData: modelData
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

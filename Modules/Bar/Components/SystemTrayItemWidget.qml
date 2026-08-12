import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.Core
import qs.Components.Visual

MouseArea {
    id: root

    property var trayItemData: null
    readonly property bool popupOpen: MatusOverlays.systemTrayPopup && MatusOverlays.systemTrayPopup.isOpen && MatusOverlays.systemTrayPopup.anchorWidget === root
    readonly property real _stateOpacity: root.containsPress ? Theming.opacityPress : (root.containsMouse || root.popupOpen) ? Theming.opacityHover : 0

    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    implicitWidth: Theming.barPillHeight
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight
    onClicked: function(mouse) {
        ripple.triggerRipple(mouse.x, mouse.y);
        if (!trayItemData)
            return ;

        if (mouse.button === Qt.LeftButton) {
            if (trayItemData.onlyMenu && trayItemData.hasMenu)
                MatusOverlays.toggleSystemTray(root, trayItemData);
            else
                trayItemData.activate();
        } else if (mouse.button === Qt.RightButton) {
            if (trayItemData.hasMenu)
                MatusOverlays.toggleSystemTray(root, trayItemData);

        } else if (mouse.button === Qt.MiddleButton) {
            trayItemData.secondaryActivate();
        }
    }
    onWheel: function(wheel) {
        if (!trayItemData)
            return ;

        var horizontal = Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y);
        trayItemData.scroll(horizontal ? wheel.angleDelta.x : wheel.angleDelta.y, horizontal);
    }

    Rectangle {
        id: bgHighlight

        anchors.fill: parent
        radius: height / 2
        color: Theming.withAlpha(Theming.primary, root._stateOpacity)
        visible: root._stateOpacity > 0

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: bgHighlight.radius
        rippleColor: Theming.primary
    }

    IconImage {
        id: iconImage

        anchors.centerIn: parent
        width: Theming.iconSizeSm
        height: Theming.iconSizeSm
        source: root.trayItemData ? root.trayItemData.icon : ""
        asynchronous: true
        layer.enabled: MatusConfig.barTrayIconStyle !== 0

        layer.effect: MultiEffect {
            colorization: MatusConfig.barTrayIconStyle === 2 ? 1 : 0.4
            colorizationColor: Theming.primary
            saturation: MatusConfig.barTrayIconStyle === 2 ? -1 : -0.25
            contrast: MatusConfig.barTrayIconStyle === 2 ? 0.25 : 0
            brightness: MatusConfig.barTrayIconStyle === 2 ? -0.25 : 0
        }
    }
}

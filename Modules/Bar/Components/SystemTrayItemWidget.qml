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
    property bool popupOpen: false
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
            return;
        if (mouse.button === Qt.LeftButton) {
            if (trayItemData.onlyMenu && trayItemData.hasMenu)
                root.popupOpen = !root.popupOpen;
            else
                trayItemData.activate();
        } else if (mouse.button === Qt.RightButton) {
            if (trayItemData.hasMenu)
                root.popupOpen = !root.popupOpen;
        } else if (mouse.button === Qt.MiddleButton) {
            trayItemData.secondaryActivate();
        }
    }

    onWheel: function(wheel) {
        if (!trayItemData)
            return;
        var horizontal = Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y);
        trayItemData.scroll(horizontal ? wheel.angleDelta.x : wheel.angleDelta.y, horizontal);
    }

    onPopupOpenChanged: {
        if (popupOpen) {
            menuLoader.active = true;
        }
    }

    Rectangle {
        id: bgHighlight

        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, root._stateOpacity)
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
            colorization: MatusConfig.barTrayIconStyle === 2 ? 1.0 : 0.40
            colorizationColor: Theming.primary
            saturation: MatusConfig.barTrayIconStyle === 2 ? -1.0 : -0.25
            contrast: MatusConfig.barTrayIconStyle === 2 ? 0.25 : 0.0
            brightness: MatusConfig.barTrayIconStyle === 2 ? -0.25 : 0.0
        }
    }

    Loader {
        id: menuLoader

        active: false
        source: Qt.resolvedUrl("SystemTrayPopup.qml")

        onLoaded: {
            item.trayItemWidget = root;
            
            item.closeFinished.connect(function() {
                menuLoader.active = false;
            });
            item.closeRequested.connect(function() {
                root.popupOpen = false;
            });
        }
    }

    Binding {
        target: menuLoader.item
        property: "popupOpen"
        value: root.popupOpen
        when: menuLoader.status === Loader.Ready
    }

    Binding {
        target: menuLoader.item
        property: "trayItemData"
        value: root.trayItemData
        when: menuLoader.status === Loader.Ready
    }
}

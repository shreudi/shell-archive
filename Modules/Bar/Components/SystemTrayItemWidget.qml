import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.Core
import qs.Components

MouseArea {
    id: root

    property var trayItemData: null
    property bool popupOpen: false

    function getTrayIcon(icon) {
        if (!icon) return "";
        if (typeof icon !== 'string' && !(icon instanceof String)) return "";
        if (icon.includes("?path=")) {
            var parts = icon.split("?path=");
            var name = parts[0];
            var path = parts[1];
            return "file://" + path + "/" + name.substring(name.lastIndexOf("/") + 1);
        }
        if (icon.startsWith("/") && !icon.startsWith("file://")) {
            return "file://" + icon;
        }
        return icon;
    }

    acceptedButtons: Qt.LeftButton
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    implicitWidth: Theming.barPillHeight
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    onClicked: function(mouse) {
        ripple.triggerRipple(mouse.x, mouse.y);
        if (trayItemData && trayItemData.hasMenu) {
            root.popupOpen = !root.popupOpen;
        }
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
        color: root.containsMouse || root.popupOpen ? Theming.withAlpha(Theming.primary, Theming.opacityHover) : "transparent"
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
        source: root.getTrayIcon(root.trayItemData ? root.trayItemData.icon : "")
        asynchronous: true
        layer.enabled: MatusConfig.barTrayTintIcons
        layer.effect: MultiEffect {
            colorization: 1.0
            colorizationColor: Theming.primary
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

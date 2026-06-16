import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.Core
import qs.Components
import "../../Bar/Widgets"

MouseArea {
    id: root

    property var trayItemData: null
    property bool popupOpen: false
    property bool _showing: false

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

    Timer {
        id: showAnimTimer

        interval: 10
        onTriggered: root._showing = true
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
    }

    Loader {
        id: menuLoader

        active: root.popupOpen
        onActiveChanged: {
            if (active) {
                showAnimTimer.start();
            } else {
                root._showing = false;
            }
        }

        sourceComponent: PanelWindow {
            id: menuWindow

            visible: true
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            WlrLayershell.namespace: "matushell:tooltip"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Binding {
                target: menuWindow
                property: "screen"
                value: root.QsWindow ? root.QsWindow.screen : undefined
                when: root.QsWindow != null && root.QsWindow.screen != null
            }

            // Click outside to dismiss the menu
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: {
                    root.popupOpen = false;
                }
            }

            Rectangle {
                id: menuBackground

                radius: Theming.radius
                color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.panelTransparency)
                transformOrigin: Item.Top
                opacity: root._showing ? 1 : 0
                scale: root._showing ? 1 : 0.92
                implicitWidth: menuContent.implicitWidth
                implicitHeight: menuContent.implicitHeight

                x: {
                    if (!root || !root.QsWindow) return 0;
                    var pos = root.QsWindow.mapFromItem(root, 0, 0);
                    var calculatedX = pos.x + (root.width - implicitWidth) / 2;
                    return Math.max(Theming.spacingSm, Math.min(calculatedX, screen.width - implicitWidth - Theming.spacingSm));
                }

                y: {
                    if (!root || !root.QsWindow) return 0;
                    var pos = root.QsWindow.mapFromItem(root, 0, root.height);
                    var calculatedY = pos.y + Theming.spacingSm;
                    if (calculatedY + implicitHeight > screen.height - Theming.spacingSm) {
                        calculatedY = pos.y - implicitHeight - Theming.spacingSm;
                    }
                    return calculatedY;
                }

                Behavior on opacity {
                    NumberAnimation { duration: Theming.plainDurationShort3 }
                }
                Behavior on scale {
                    NumberAnimation { duration: Theming.plainDurationShort3; easing.type: Easing.OutQuad }
                }

                SystemTrayItemMenu {
                    id: menuContent

                    menuHandle: root.trayItemData ? root.trayItemData.menu : null
                    trayTitle: root.trayItemData ? root.trayItemData.title : ""
                    trayIcon: root.trayItemData ? root.getTrayIcon(root.trayItemData.icon) : ""
                    onTriggered: {
                        root.popupOpen = false;
                    }
                }
            }
        }
    }
}

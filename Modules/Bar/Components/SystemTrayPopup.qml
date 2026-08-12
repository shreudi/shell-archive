pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Overlays

MatusAnchoredOverlay {
    id: root

    property var trayItemData: null

    function toggle(widget, data) {
        if (isOpen && anchorWidget === widget) {
            close();
        } else {
            if (isOpen) {
                close();
            }
            anchorWidget = widget;
            trayItemData = data;
            open();
        }
    }

    popupWidth: 260 // Constant width to prevent NaN calculations and window resize lag
    popupHeight: 500 // Constant height to prevent Wayland window resizing lag
    contentHeight: menuContent.implicitHeight
    windowNamespace: "matushell:traymenu"

    onCloseRequested: {
        close();
    }

    onCloseFinished: {
        anchorWidget = null;
        trayItemData = null;
    }

    Component.onCompleted: {
        MatusOverlays.systemTrayPopup = root;
    }

    SystemTrayItemMenu {
        id: menuContent

        disableHeightAnimation: root.isConnected && root.slideAnimating
        menuHandle: root.trayItemData ? root.trayItemData.menu : null
        trayTitle: root.trayItemData ? root.trayItemData.title : ""
        trayIcon: root.trayItemData ? root.trayItemData.icon : ""

        onTriggered: {
            root.closeRequested();
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Overlays

// Tray item menu popout: anchors to the clicked tray widget (not a bar
// section), hosted warm inside ShellOverlays. Registered into
// MatusOverlays.systemTrayPopup so tray widgets can check its open state.
MatusBarPopout {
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

    // Constant dimensions prevent NaN calculations and Wayland window resize lag
    popupWidth: 260
    popupHeight: 500
    contentHeight: menuContent.implicitHeight
    fastOpen: true

    onCloseRequested: close()

    onCloseFinished: {
        anchorWidget = null;
        trayItemData = null;
    }

    Component.onCompleted: {
        MatusOverlays.systemTrayPopup = root;
    }

    SystemTrayItemMenu {
        id: menuContent

        menuHandle: root.trayItemData ? root.trayItemData.menu : null
        trayTitle: root.trayItemData ? root.trayItemData.title : ""
        trayIcon: root.trayItemData ? root.trayItemData.icon : ""

        onTriggered: root.closeRequested()
    }
}

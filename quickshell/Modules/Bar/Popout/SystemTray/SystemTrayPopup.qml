pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Bar
import qs.Modules.Bar.Popout

// Tray item menu popout: anchors to the clicked tray widget (not a bar
// section), hosted destroy-on-close inside ShellOverlays. Registered into
// MatusOverlays.systemTrayPopup so tray widgets can check its open state.
BarPopout {
    id: root

    property var trayItemData: null
    readonly property real maxHeight: {
        const available = !bar || !bar.screen ? 360 : (bar.geometry && bar.geometry.isVertical ? Math.max(160, bar.screen.height - 2 * MatusConfig.bar.floatEdgeMargin - 80) : Math.max(160, (bar.geometry && bar.geometry.orientation === BarGeometry.Orientation.Horizontal && bar.geometry.edge === BarGeometry.Edge.End) ? (bar.geometry.startPos - 80) : (bar.screen.height - (bar.geometry.endPos + 80))))
        return Math.min(380 * Theming.paddingMultiplier, available)
        // capped to 380
    }

    function toggle(widget, data) {
        if (isOpen && anchorWidget === widget) {
            close()
            return
        }
        if (isOpen) {
            anchorWidget = widget
            trayItemData = data
            reanchor()
            return
        }
        anchorWidget = widget
        trayItemData = data
        open()
    }

    // Constant width and rounded height prevent NaN calculations and Wayland window resize lag
    popupWidth: 260
    popupHeight: Math.round(maxHeight)
    contentHeight: Math.min(menuContent.implicitHeight, Math.round(maxHeight))

    onCloseRequested: close()

    onCloseFinished: {
        anchorWidget = null
        trayItemData = null
    }

    Component.onCompleted: {
        MatusOverlays.systemTrayPopup = root
    }

    Component.onDestruction: {
        if (MatusOverlays.systemTrayPopup === root)
            MatusOverlays.systemTrayPopup = null
    }

    SystemTrayItemMenu {
        id: menuContent

        anchors.fill: parent
        animateHeight: root.isOpen && root.contentSpatialProgress >= 1
        menuHandle: root.trayItemData ? root.trayItemData.menu : null
        trayTitle: root.trayItemData ? root.trayItemData.title : ""
        trayIcon: root.trayItemData ? root.trayItemData.icon : ""

        onTriggered: root.closeRequested()
    }
}

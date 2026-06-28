import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Components

PanelWindow {
    id: rootWindow

    property var trayItemWidget: null
    property bool popupOpen: false
    property var trayItemData: null

    signal closeRequested()
    signal closeFinished()

    onPopupOpenChanged: {
        if (popupOpen) MatusOverlays.activePopups++;
        else MatusOverlays.activePopups--;
    }

    visible: true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:traymenu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Binding {
        target: rootWindow
        property: "screen"
        value: rootWindow.trayItemWidget && rootWindow.trayItemWidget.QsWindow ? rootWindow.trayItemWidget.QsWindow.screen : undefined
        when: rootWindow.trayItemWidget != null && rootWindow.trayItemWidget.QsWindow != null && rootWindow.trayItemWidget.QsWindow.screen != null
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: rootWindow.popupOpen
        spatialDuration: Theming.motionDurationFastSpatial
        spatialCurve: Theming.motionCurveDefaultSpatial
        onCloseFinished: {
            rootWindow.closeFinished();
        }
    }

    // Click outside to dismiss the menu
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: {
            rootWindow.closeRequested();
        }
    }

    Rectangle {
        id: menuBackground

        radius: Theming.radius
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.baseTransparency)
        transformOrigin: Item.Top
        opacity: panelAnim.panelOpacity
        scale: panelAnim.panelScale
        implicitWidth: menuContent.implicitWidth
        implicitHeight: menuContent.implicitHeight

        focus: true
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                rootWindow.closeRequested();
                event.accepted = true;
            }
        }

        Component.onCompleted: forceActiveFocus()

        x: {
            var widget = rootWindow.trayItemWidget;
            if (!widget || !widget.QsWindow || !rootWindow.screen) return 0;
            var pos = widget.QsWindow.mapFromItem(widget, 0, 0);
            var calculatedX = pos.x + (widget.width - implicitWidth) / 2;
            return Math.max(Theming.spacingSm, Math.min(calculatedX, rootWindow.screen.width - implicitWidth - Theming.spacingSm));
        }

        y: {
            var widget = rootWindow.trayItemWidget;
            if (!widget || !widget.QsWindow || !rootWindow.screen) return 0;
            var pos = widget.QsWindow.mapFromItem(widget, 0, widget.height);
            var topPad = MatusConfig.barMode === "float" ? MatusConfig.barFlatTopMargin : 0;
            var frameInset = MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0;
            var contentHeight = Theming.barHeight + Theming.barPadding;
            var barBottomY = contentHeight + topPad + frameInset;
            var calculatedY = barBottomY + Theming.spacingSm;
            if (calculatedY + implicitHeight > rootWindow.screen.height - Theming.spacingSm && pos.y > rootWindow.screen.height / 2) {
                return pos.y - implicitHeight - Theming.spacingSm - panelAnim.panelOffsetY;
            }
            return calculatedY + panelAnim.panelOffsetY;
        }

        SystemTrayItemMenu {
            id: menuContent

            menuHandle: rootWindow.trayItemData ? rootWindow.trayItemData.menu : null
            trayTitle: rootWindow.trayItemData ? rootWindow.trayItemData.title : ""
            trayIcon: rootWindow.trayItemData ? rootWindow.trayItemData.icon : ""
            onTriggered: {
                rootWindow.closeRequested();
            }
        }
    }
}

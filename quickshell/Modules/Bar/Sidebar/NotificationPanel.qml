pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Modules.Notifications
import qs.Modules.Bar.Popout

// Notification history popout panel (Sidebar module): BarPopout wrapper listing notifications
// with incremental model sync and empty state. Loaded warm inside ShellOverlays.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property alias isOpen: overlay.isOpen

    // --- Panel Sizing ---
    readonly property int panelWidth: 400
    readonly property int maxHeight: !bar || !bar.screen ? 600 : Math.max(300, bar.screen.height - 80)
    property real sessionMaxHeight: 500
    readonly property real contentHeight: Math.max(0, sessionMaxHeight - overlay.overshootBuffer)

    signal closeFinished

    // --- Functions ---
    function open() {
        if (!bar || isOpen)
            return
        MatusLogger.log("Notif", "Opening notification panel")
        sessionMaxHeight = Math.min(maxHeight, 600 + overlay.overshootBuffer)
        overlay.open()
    }

    function close() {
        MatusLogger.log("Notif", "Closing notification panel")
        overlay.close()
    }

    function toggle() {
        isOpen ? close() : open()
    }

    anchors.fill: parent

    BarPopout {
        id: overlay

        bar: root.bar
        toggleWidgetId: "notificationToggle"
        popupWidth: root.panelWidth
        popupHeight: root.sessionMaxHeight
        contentHeight: root.contentHeight
        onCloseRequested: root.close()
        onCloseFinished: {
            notifView.resetTab()
            root.closeFinished()
        }

        NotificationView {
            id: notifView

            anchors.fill: parent
            anchors.margins: Theming.panelPadding
            isOpen: root.isOpen
            onCloseRequested: root.close()
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Notifications

// Notifications view in the sidebar: surfaceContainerLow canvas wrapping the
// shared notification center (active/history tab stack) as the sidebar's second page.
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Signals ---
    signal closeRequested

    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)

    onIsOpenChanged: {
        if (!isOpen)
            notifView.resetTab()
    }

    NotificationView {
        id: notifView

        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        isOpen: root.isOpen
        onCloseRequested: root.closeRequested()
    }
}

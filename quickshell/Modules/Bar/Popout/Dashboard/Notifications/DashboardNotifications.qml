pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Bar.Popout.Notifications

// Dashboard notifications view: full-card notification center using
// StackView transitions between Active Notifications and History, controlled
// by a unified bottom bar (clear current tab, live counters, and history toggle)
// matching the exact structure and behavior of NotificationPanel.
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var bar: null

    // --- Signals ---
    signal focusRequested

    onIsOpenChanged: {
        if (!isOpen)
            notifView.resetTab();
    }

    implicitWidth: Math.round(500 * Theming.paddingMultiplier)
    implicitHeight: Math.round(440 * Theming.paddingMultiplier)
    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    NotificationView {
        id: notifView

        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        isOpen: root.isOpen
        onCloseRequested: root.focusRequested()
    }
}

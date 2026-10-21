pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Polkit
import qs.Modules.Bar.Island.Widgets
import qs.Modules.Bar.Popout.Dashboard

// Dedicated Expanded State for the Dynamic Island:
// Hosts and orchestrates the expanded panel modes:
// 1. Dashboard panel (quick tools, glances, sub-views)
// 2. Session power menu grid (poweroff, reboot, suspend, lock, logout)
// 3. Inline Polkit authentication prompt (privileged execution auth)
Item {
    id: root

    enum Mode {
        None,
        Dashboard,
        PowerMenu,
        Polkit,
        NotificationPopup
    }

    // --- Public API ---
    property var bar: null
    property int mode: IslandExpandedState.Mode.None
    readonly property bool isHomeView: dashboardContent ? dashboardContent.activeIndex === 0 : true
    readonly property real activeViewProgress: Math.max(dashboardContent.opacity, powerContent.opacity, authContent.opacity, notifPopupContent.opacity)

    signal focusRequested
    signal closeRequested

    // --- JavaScript Functions ---
    function selectDashboardView(viewIndexOrName) {
        dashboardContent.selectView(dashboardContent.viewIndex(viewIndexOrName || "home"));
    }

    function getDashboardViewIndex(viewIndexOrName) {
        return dashboardContent.viewIndex(viewIndexOrName || "home");
    }

    function getDashboardActiveIndex() {
        return dashboardContent.activeIndex;
    }

    function closeSession() {
        dashboardContent.closeSession();
    }

    function forceFocus() {
        if (mode === IslandExpandedState.Mode.Polkit)
            authContent.forceFocusInput();
        else if (mode === IslandExpandedState.Mode.PowerMenu)
            powerContent.forceActiveFocus();
        else if (mode === IslandExpandedState.Mode.Dashboard)
            dashboardContent.forceActiveFocus();
    }

    // --- Layout & Geometry ---
    clip: true
    implicitWidth: {
        if (mode === IslandExpandedState.Mode.Polkit)
            return authContent.implicitWidth;
        if (mode === IslandExpandedState.Mode.PowerMenu)
            return powerContent.implicitWidth;
        if (mode === IslandExpandedState.Mode.NotificationPopup)
            return notifPopupContent.implicitWidth;
        return dashboardContent.implicitWidth;
    }
    implicitHeight: {
        if (mode === IslandExpandedState.Mode.Polkit)
            return authContent.implicitHeight;
        if (mode === IslandExpandedState.Mode.PowerMenu)
            return powerContent.implicitHeight;
        if (mode === IslandExpandedState.Mode.NotificationPopup)
            return notifPopupContent.implicitHeight;
        return dashboardContent.implicitHeight;
    }

    // Full-surface hover sink
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        z: -1
    }

    // Dashboard expanded state: quick tools, glances, and sub-views
    DashboardContent {
        id: dashboardContent

        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        isOpen: root.mode === IslandExpandedState.Mode.Dashboard
        bar: root.bar
        showNav: false
        opacity: isOpen ? 1 : 0
        visible: opacity > 0.01

        onFocusRequested: root.focusRequested()

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    // Power menu expanded state: session management grid
    IslandPowerMenu {
        id: powerContent

        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        active: root.mode === IslandExpandedState.Mode.PowerMenu
        opacity: active ? 1 : 0
        visible: opacity > 0.01

        onCloseRequested: root.closeRequested()

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    // Polkit expanded state: inline privileged action authentication
    PolkitAuthCard {
        id: authContent

        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        isOpen: root.mode === IslandExpandedState.Mode.Polkit
        opacity: isOpen ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    // Notification popup expanded state: inline toast card
    IslandNotificationPopup {
        id: notifPopupContent

        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        active: root.mode === IslandExpandedState.Mode.NotificationPopup
        opacity: active ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }
    }
}

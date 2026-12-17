pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Modules.Bar
import qs.Modules.Hub
import qs.Modules.Notifications
import qs.Modules.Bar.Modal
import qs.Modules.Bar.Sidebar as BarSidebar
import qs.Modules.Bar.Popout.ActiveWindow
import qs.Modules.Bar.Popout.Dashboard
import qs.Modules.Bar.Popout.MediaPlayer
import qs.Modules.Bar.Popout.PowerProfile
import qs.Modules.Bar.Popout.SystemMonitor
import qs.Modules.Bar.Popout.SystemTray as SystemTray
import qs.Modules.Bar.Popout.Taskbar as TaskbarPopout

// Host for every bar widget panels and overlays
// Also provide toggle signal for them
Item {
    id: root

    required property var bar

    // --- Local State ---
    readonly property bool isDynamicIslandNotifs: root.bar && root.bar.geometry.isDynamicIslandActive && MatusConfig.bar.island.notificationsPopup

    // Lifecycle registry
    Component.onCompleted: {
        MatusOverlays.registerOverlay("sidebar", sidebarLoader, true)
        MatusOverlays.registerOverlay("mediaPlayer", mediaPlayerLoader, false)
        MatusOverlays.registerOverlay("dashboard", dashboardLoader, true)
        MatusOverlays.registerOverlay("powerProfile", powerProfileLoader, false)
        MatusOverlays.registerOverlay("systemMonitor", systemMonitorLoader, false)
        MatusOverlays.registerOverlay("activeWindow", activeWindowLoader, false)
        MatusOverlays.registerOverlay("systemTray", systemTrayLoader, false)
        MatusOverlays.registerOverlay("taskbarPreview", taskbarPreviewLoader, false)
        MatusOverlays.registerOverlay("powerMenu", powerMenuLoader, false)
        MatusOverlays.registerOverlay("hub", hubLoader, false)
    }

    // Fill the parent so descendants using anchors.fill propagate the screen-sized geometry.
    // Without this, the click-outside scrim in BarPopout collapses to 0×0 and
    // clicks outside an open popup are swallowed by the shell surface instead of triggering closeRequested.
    anchors.fill: parent

    // Adaptive contrast scrim
    LazyLoader {
        id: adaptiveShadowLoader

        active: root.bar && root.bar.geometry.isTransparent && MatusConfig.bar.adaptiveShadow && !MatusEditMode.presented

        AdaptiveShadow {
            bar: root.bar
        }
    }

    // Persistent notification toast surface; visibility and input masking are managed reactively (gotchas.md §4)
    // Suppressed in island mode when the island renders its own notification popups
    Notifications {
        bar: root.bar
        suppressed: root.isDynamicIslandNotifs || MatusEditMode.presented
    }

    Loader {
        id: sidebarLoader

        active: false
        anchors.fill: parent
        asynchronous: true
        onLoaded: MatusOverlays.notifyLoaded("sidebar")

        sourceComponent: BarSidebar.Sidebar {
            bar: root.bar
            hubToggleFn: () => MatusOverlays.requestOverlay("hub")
            // Destroy-on-close loader, so active tracks the Hub's open state.
            settingsOpen: hubLoader.active
        }
    }

    Loader {
        id: powerProfileLoader

        active: false
        anchors.fill: parent
        asynchronous: true
        onLoaded: MatusOverlays.notifyLoaded("powerProfile")

        sourceComponent: PowerProfile {
            bar: root.bar
            onCloseFinished: powerProfileLoader.active = false
        }
    }

    Loader {
        id: mediaPlayerLoader

        active: false
        anchors.fill: parent
        asynchronous: true
        onLoaded: MatusOverlays.notifyLoaded("mediaPlayer")

        sourceComponent: MediaPlayer {
            bar: root.bar
            onCloseFinished: mediaPlayerLoader.active = false
        }
    }

    Loader {
        id: dashboardLoader

        active: false
        anchors.fill: parent
        asynchronous: true
        onLoaded: MatusOverlays.notifyLoaded("dashboard")

        sourceComponent: Dashboard {
            bar: root.bar
        }
    }

    Loader {
        id: systemMonitorLoader

        active: false
        anchors.fill: parent
        asynchronous: true
        onLoaded: MatusOverlays.notifyLoaded("systemMonitor")

        sourceComponent: SystemMonitor {
            bar: root.bar
            onCloseFinished: systemMonitorLoader.active = false
        }
    }

    Loader {
        id: activeWindowLoader

        active: false
        anchors.fill: parent
        asynchronous: true
        onLoaded: MatusOverlays.notifyLoaded("activeWindow")

        sourceComponent: ActiveWindow {
            bar: root.bar
            onCloseFinished: activeWindowLoader.active = false
        }
    }

    Loader {
        id: systemTrayLoader

        active: false
        anchors.fill: parent
        asynchronous: true
        onLoaded: MatusOverlays.notifyLoaded("systemTray")

        sourceComponent: SystemTray.SystemTrayPopup {
            bar: root.bar
            onCloseFinished: systemTrayLoader.active = false
        }
    }

    Loader {
        id: taskbarPreviewLoader

        active: false
        anchors.fill: parent
        asynchronous: true
        onLoaded: MatusOverlays.notifyLoaded("taskbarPreview")

        sourceComponent: TaskbarPopout.TaskbarPreviewPopup {
            bar: root.bar
            onCloseFinished: taskbarPreviewLoader.active = false
        }
    }

    LazyLoader {
        id: powerMenuLoader

        active: false

        PowerMenu {
            bar: root.bar
            onCloseFinished: powerMenuLoader.active = false
        }
    }

    LazyLoader {
        id: hubLoader

        active: false

        Hub {
            onCloseFinished: hubLoader.active = false
        }
    }

    // Unpin confirmation modal for taskbar widget
    MatusConfirmPopup {
        id: taskbarUnpinPopup

        property string _pendingAppId: ""

        bar: root.bar
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        onConfirmed: {
            if (_pendingAppId !== "")
                MatusTaskbarService.togglePin(_pendingAppId)
            _pendingAppId = ""
        }
        onCancelled: _pendingAppId = ""
    }

    // To toggle overlays
    Connections {
        function onToggleSidebar() {
            MatusOverlays.requestOverlay("sidebar", "toggleToPage", [0])
        }

        function onToggleControlCenter() {
            if (MatusConfig.bar.widgets.controlCenter.clickAction === "dashboard") {
                MatusOverlays.toggleDashboard("controlcenter", null)
                return
            }
            // Control Center lives as the sidebar's first view (page 0)
            MatusOverlays.requestOverlay("sidebar", "toggleToPage", [0])
        }

        function onTogglePowerMenu() {
            // island renders a different one not this modal
            if (root.bar && root.bar.geometry.isDynamicIslandActive && MatusConfig.bar.island.power)
                return
            MatusOverlays.requestOverlay("powerMenu")
        }

        function onToggleNotifPanel() {
            if (MatusConfig.bar.widgets.notifications.clickAction === "dashboard") {
                MatusOverlays.toggleDashboard("notifications", null)
                return
            }
            // The notification panel lives as the sidebar's second view
            MatusOverlays.requestOverlay("sidebar", "toggleToPage", [1])
        }

        function onToggleMediaPlayer(anchorWidget) {
            if (MatusConfig.bar.widgets.mediaPlayer.clickAction === "dashboard") {
                MatusOverlays.toggleDashboard("music", anchorWidget || null)
                return
            }
            if (anchorWidget)
                MatusOverlays.requestOverlay("mediaPlayer", "toggleWithAnchor", [anchorWidget])
            else
                MatusOverlays.requestOverlay("mediaPlayer")
        }

        function onToggleDashboard(view, anchorWidget) {
            if (root.bar && root.bar.geometry.isDynamicIslandActive)
                return
            MatusOverlays.requestOverlay("dashboard", "toggleWithView", [view || "home", anchorWidget || null])
        }

        function onTogglePowerProfile(anchorWidget) {
            if (MatusConfig.bar.widgets.powerProfile.clickAction === "dashboard") {
                MatusOverlays.toggleDashboard("battery", anchorWidget || null)
                return
            }
            if (anchorWidget)
                MatusOverlays.requestOverlay("powerProfile", "toggleWithAnchor", [anchorWidget])
            else
                MatusOverlays.requestOverlay("powerProfile")
        }

        function onToggleSystemMonitor() {
            MatusOverlays.requestOverlay("systemMonitor")
        }

        function onToggleActiveWindow(anchorWidget) {
            MatusOverlays.requestOverlay("activeWindow", "toggleWithAnchor", [anchorWidget || null])
        }

        function onToggleHub() {
            MatusOverlays.requestOverlay("hub")
        }

        function onToggleHubChapter(chapterIdx, subPageIdx) {
            MatusOverlays.requestOverlay("hub", "openChapter", [chapterIdx, subPageIdx])
        }

        function onToggleWallpaperPicker() {
            MatusOverlays.requestOverlay("hub", "toggleWallpaperPicker")
        }

        function onToggleWidgetSettings(subPageIdx) {
            MatusOverlays.requestOverlay("hub", "toggleWidgetSettings", [subPageIdx])
        }

        function onToggleSystemTray(anchorWidget, trayItemData) {
            MatusOverlays.requestOverlay("systemTray", "toggle", [anchorWidget, trayItemData])
        }

        function onShowTaskbarPreview(anchorWidget, appData) {
            MatusOverlays.requestOverlay("taskbarPreview", "showApp", [anchorWidget, appData])
        }

        function onHideTaskbarPreview() {
            if (MatusOverlays.taskbarPreviewPopup)
                MatusOverlays.taskbarPreviewPopup.hidePreview()
        }

        function onConfirmUnpinTaskbarApp(appId) {
            taskbarUnpinPopup._pendingAppId = appId
            taskbarUnpinPopup.show("Unpin App", "", "Are you sure you want to remove this app from the taskbar?", "Unpin")
        }

        target: MatusOverlays
    }
}

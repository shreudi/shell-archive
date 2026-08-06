pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Overlays
import qs.Modules.Hub
import qs.Modules.Hub.Tabs.Panels
import qs.Modules.Hub.Tabs.Services
import qs.Modules.Hub.Tabs.User
import qs.Modules.Hub.Tabs.Wallpaper

MatusCenteredOverlay {
    id: root

    function routeToTab(tabIndex) {
        sidebar.showUserView = false;
        sidebar.activeTab = tabIndex;
        if (!isOpen)
            open();
    }

    function togglePanelsSettings() {
        if (isOpen && sidebar.activeTab === 4 && !sidebar.showUserView) {
            close();
        } else {
            sidebar.showUserView = false;
            sidebar.activeTab = 4;
            if (!isOpen)
                open();
        }
    }

    function toggleWallpaperPicker() {
        if (isOpen && sidebar.activeTab === 0 && !sidebar.showUserView && wallpaperView.subViewIndex === 1) {
            close();
        } else {
            sidebar.showUserView = false;
            sidebar.activeTab = 0;
            // Deferred so the onActiveTabChanged reset (if any) runs first; the
            // explicit set then wins regardless of signal timing.
            Qt.callLater(function () {
                wallpaperView.subViewIndex = 1;
            });
            if (!isOpen)
                open();
        }
    }

    windowNamespace: "matushell:hub"
    modalWidth: 1150
    modalHeight: 700

    onCloseRequested: root.close()
    onCloseFinished: {
        panelsView.resetDropdowns();
    }

    Connections {
        function onActiveTabChanged() {
            wallpaperView.subViewIndex = 0;
            panelsView.subViewIndex = 0;
            servicesView.subViewIndex = 0;
        }

        target: sidebar
    }

    // Root layout: sidebar + content stack
    RowLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingLg
        spacing: Theming.spacingLg

        // --- LEFT SIDEBAR PANEL ---
        Rectangle {
            Layout.preferredWidth: 260
            Layout.fillHeight: true
            color: "transparent"

            HubSidebar {
                id: sidebar

                anchors.fill: parent
            }
        }

        // --- RIGHT CONTENT PANE ---
        StackLayout {
            id: viewStack

            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: sidebar.showUserView ? 8 : sidebar.activeTab

            WallpaperTab {
                id: wallpaperView

                overlay: root
                barWindow: root.barWindow
            }

            WipView {
                title: "Network Settings"
            }

            WipView {
                title: "Connected Devices"
            }

            WipView {
                title: "Audio Settings"
            }

            PanelsTab {
                id: panelsView

                overlay: root
            }

            ServicesTab {
                id: servicesView
            }

            WipView {
                title: "Plugins"
            }

            WipView {
                title: "Updates"
            }

            UserAccountView {
                overlay: root
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Overlays
import qs.Modules.Hub.Views

MatusCenteredOverlay {
    id: root

    function routeToTab(tabIndex) {
        sidebar.activeTab = tabIndex;
        if (!isOpen)
            open();
    }

    function toggleWallpaperPicker() {
        if (isOpen && sidebar.activeTab === 0 && wallpaperView.subViewIndex === 1) {
            close();
        } else {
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
    modalWidth: 1200
    modalHeight: 660

    onCloseRequested: root.close()
    onCloseFinished: {
        panelsView.resetDropdowns();
    }

    Connections {
        function onActiveTabChanged() {
            wallpaperView.subViewIndex = 0;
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
            currentIndex: sidebar.activeTab

            WallpaperView {
                id: wallpaperView

                overlay: root
                barWindow: root.barWindow
            }

            BackgroundElementsView {
                id: backgroundElementsView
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

            WipView {
                title: "Updates"
            }

            WipView {
                title: "Plugins"
            }

            PanelsView {
                id: panelsView
            }
        }
    }
}

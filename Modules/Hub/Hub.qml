pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Overlays
import qs.Modules.Hub.Views

MatusCenteredOverlay {
    id: root

    function toggleWallpaperPicker() {
        if (!isOpen) {
            sidebar.activeTab = 0;
            const wallpaperView = viewStack.children[0];
            if (wallpaperView && wallpaperView.subViewIndex !== undefined) {
                wallpaperView.subViewIndex = 1;
            }
            open();
        } else {
            if (sidebar.activeTab === 0) {
                const wallpaperView = viewStack.children[0];
                if (wallpaperView && wallpaperView.subViewIndex === 1) {
                    close();
                } else {
                    if (wallpaperView && wallpaperView.subViewIndex !== undefined) {
                        wallpaperView.subViewIndex = 1;
                    }
                }
            } else {
                sidebar.activeTab = 0;
                const wallpaperView = viewStack.children[0];
                if (wallpaperView && wallpaperView.subViewIndex !== undefined) {
                    wallpaperView.subViewIndex = 1;
                }
            }
        }
    }

    windowNamespace: "matushell:wallpaperpicker"
    modalWidth: 1200
    modalHeight: 660

    onCloseRequested: root.close()

    Connections {
        function onActiveTabChanged() {
            wallpaperView.subViewIndex = 0;
        }

        target: sidebar
    }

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

            WipView {
                title: "Background Elements"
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

            WipView {
                title: "Panels"
            }
        }
    }
}

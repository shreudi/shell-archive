pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.Core
import qs.Modules.Hub
import qs.Modules.Hub.Tabs.Panels
import qs.Modules.Hub.Tabs.Services
import qs.Modules.Hub.Tabs.User
import qs.Modules.Hub.Tabs.Wallpaper

FloatingWindow {
    id: root

    // --- Public API ---
    property var barWindow: null
    property bool isOpen: visible

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        visible = true;
    }

    function close() {
        visible = false;
        closeFinished();
    }

    function toggle() {
        visible ? close() : open();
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

    // --- Bindings & Window Config ---
    title: "matushell:hub"
    visible: false
    color: "transparent"
    width: 1190
    height: 740

    onCloseRequested: close()
    onClosed: close()
    onCloseFinished: {
        panelsView.resetDropdowns();
    }

    // --- Child Objects ---
    Connections {
        function onActiveTabChanged() {
            wallpaperView.subViewIndex = 0;
            panelsView.subViewIndex = 0;
            servicesView.subViewIndex = 0;
        }

        target: sidebar
    }

    Item {
        id: container

        x: 20
        y: 20
        width: 1150
        height: 700

        // Background separated from content so the MultiEffect shadow doesn't distort text/icons.
        Rectangle {
            id: bgRect

            anchors.fill: parent
            color: Theming.surfaceContainer
            opacity: MatusConfig.baseTransparency
            radius: Theming.radiusLg
            layer.enabled: true
            layer.smooth: true

            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Theming.shellShadowColor
                shadowOpacity: Theming.shellShadowOpacity
                shadowBlur: Theming.shellShadowBlur
                shadowVerticalOffset: Theming.shellShadowOffsetY
                shadowHorizontalOffset: Theming.shellShadowOffsetX
            }
        }

        // Root layout: sidebar + content stack
        RowLayout {
            anchors.fill: parent
            anchors.margins: Theming.spacingLg
            spacing: Theming.spacingLg

            // Left sidebar
            Rectangle {
                Layout.preferredWidth: 260
                Layout.fillHeight: true
                color: "transparent"

                HubSidebar {
                    id: sidebar

                    anchors.fill: parent
                }
            }

            // Right content stack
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
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Components.Overlays
import qs.Modules.Hub
import qs.Modules.Hub.Tabs.Panels
import qs.Modules.Hub.Tabs.Services
import qs.Modules.Hub.Tabs.User
import qs.Modules.Hub.Tabs.Wallpaper

MatusFloatingWindow {
    id: root

    // --- Public API ---
    property var barWindow: null
    property bool isOpen: visible
    property bool isFloating: true

    // --- Local State ---
    // Hyprland window address — captured from the openwindow event on first open.
    // Used to match changefloatingmode events so external keybinds update the icon.
    property string windowAddress: ""

    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function open() {
        isFloating = true;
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
    implicitWidth: 1190
    implicitHeight: 740
    enableShadow: false
    minimumSize: Qt.size(960, 640)

    onCloseRequested: close()
    onClosed: close()
    onCloseFinished: {
        panelsView.resetDropdowns();
    }

    // --- Child Objects ---
    // Listen for Hyprland window events to track float state from external keybinds.
    Connections {
        function onRawEvent(event) {
            if (event.name === "openwindow") {
                // data format: "address,workspacename,class,title"
                var parts = event.data.split(",");
                if (parts.length >= 4 && parts.slice(3).join(",") === "matushell:hub")
                    root.windowAddress = parts[0];
            } else if (event.name === "changefloatingmode" && root.windowAddress !== "") {
                // data format: "address,1" (1=floating) or "address,0" (tiled)
                var parts = event.data.split(",");
                if (parts[0] === root.windowAddress)
                    root.isFloating = parts[1] === "1";
            }
        }

        target: Hyprland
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

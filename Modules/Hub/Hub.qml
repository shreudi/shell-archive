pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Components.Overlays
import qs.Modules.Hub
import qs.Modules.Hub.Tabs.User

MatusFloatingWindow {
    id: root

    // --- Public API ---
    property bool isOpen: visible
    property bool isFloating: true

    // --- Local State ---
    readonly property HubState hubState: HubState {}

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
        const onWallpaperPicker = !sidebar.showUserView && hubState.currentPageIdx === 0 && hubState.subPageIdxStack.length > 0 && hubState.subPageIdxStack[hubState.subPageIdxStack.length - 1] === 1;
        if (isOpen && onWallpaperPicker) {
            close();
        } else {
            sidebar.showUserView = false;
            hubState.currentPageIdx = 0;
            hubState.openSubPage(1);
            if (!isOpen)
                open();
        }
    }

    // --- Bindings ---
    title: "matushell:hub"
    visible: false
    implicitWidth: 1190
    implicitHeight: 740
    enableShadow: false
    minimumSize: Qt.size(960, 640)

    onCloseRequested: close()
    onClosed: close()
    onCloseFinished: {
        // Drill through the HubStackPage (StackView) to reach the active sub-page,
        // then call resetDropdowns() if available (only BarSubView exposes this).
        pagesHost.currentItem?.currentItem?.resetDropdowns?.();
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

    // Root layout: sidebar + content area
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
                hubState: root.hubState
            }
        }

        // Right content: incubated pages or user account view
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: sidebar.showUserView ? 1 : 0

            // Nexus-style incubated page host
            HubPages {
                id: pagesHost

                hubState: root.hubState
            }

            // User account (always loaded, opened via sidebar user button)
            UserAccountView {}
        }
    }
}

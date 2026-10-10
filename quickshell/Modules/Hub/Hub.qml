pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Components.Overlays
import qs.Modules.Hub
import qs.Modules.Hub.Components

MatusFloatingWindow {
    id: root

    // --- Public API ---
    property bool isFloating: true

    // --- Local State ---
    readonly property HubState hubState: HubState {}

    // Hyprland window address — captured from the openwindow event on first open.
    // Used to match changefloatingmode events so external keybinds update the icon.
    property string windowAddress: ""

    // --- Functions ---
    function toggleWallpaperPicker() {
        const stack = hubState.subPageIdxStack;
        const onWallpaperPicker = hubState.currentPageIdx === 0 && stack.length > 0 && stack[stack.length - 1] === 1;
        if (isOpen && onWallpaperPicker) {
            close();
        } else if (hubState.currentPageIdx === 0) {
            // Deep link starts from the Style home view so Back from the
            // picker returns home instead of whatever sub-page was open.
            // Cross-tab, the swap guard keeps the outgoing page from
            // reacting to the openSubPage broadcast during the fade-out.
            hubState.resetSubPages();
            hubState.openSubPage(1);
        } else {
            // Tab swap: queue for the incoming page's onCompleted replay —
            // broadcasting would hit the outgoing page (see queueSubPage).
            hubState.currentPageIdx = 0;
            hubState.queueSubPage(1);
        }
        if (!isOpen)
            open();
    }

    // Deep link from the background-widget settings handle: Background Widgets tab
    // (index 1), optionally straight into a widget's sub-page. Closes if already
    // there (toggle semantics, mirroring toggleWallpaperPicker).
    function toggleWidgetSettings(subPageIdx) {
        const idx = subPageIdx >= 0 ? subPageIdx : -1;
        const stack = hubState.subPageIdxStack;
        const onTarget = hubState.currentPageIdx === 1 && stack.length === (idx >= 0 ? 1 : 0) && (idx < 0 || stack[stack.length - 1] === idx);
        if (isOpen && onTarget) {
            close();
        } else if (hubState.currentPageIdx === 1) {
            // Live tab: reset, then broadcast so the visible page animates in.
            hubState.resetSubPages();
            if (idx >= 0)
                hubState.openSubPage(idx);
        } else {
            // Tab swap: queue for the incoming page's onCompleted replay —
            // broadcasting would hit the outgoing page (see queueSubPage).
            hubState.currentPageIdx = 1;
            if (idx >= 0)
                hubState.queueSubPage(idx);
        }
        if (!isOpen)
            open();
    }

    // --- Bindings ---
    title: "matushell:hub"
    visible: false
    implicitWidth: 1190
    implicitHeight: 740
    enableShadow: false
    minimumSize: Qt.size(960, 640)

    onVisibleChanged: {
        if (visible)
            isFloating = true;
    }

    onCloseFinished: {
        // Drill through the HubStackPage (StackView) to reach the active sub-page,
        // then call resetDropdowns() if available (only BarHome exposes this).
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
                anchors.fill: parent
                hubState: root.hubState
            }
        }

        // Right content: incubated page host (incl. user account page)
        HubPages {
            id: pagesHost

            Layout.fillWidth: true
            Layout.fillHeight: true
            hubState: root.hubState
        }
    }
}

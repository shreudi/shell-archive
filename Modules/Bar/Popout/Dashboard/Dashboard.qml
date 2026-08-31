import QtQuick
import qs.Core
import qs.Modules.Bar.Popout

// Dashboard popout: wide multi-view panel opened from the bar clock widget.
// Composes the navigation rail and view container. Loaded warm inside
// ShellOverlays.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property alias isOpen: overlay.isOpen

    // --- Layout & Geometry ---
    readonly property int popupMaxMargin: 80
    readonly property real maxHeight: !bar || !bar.screen ? 600 : Math.max(300, bar.screen.height - popupMaxMargin)

    signal closeFinished

    // --- Functions ---
    function open() {
        MatusLogger.log("Dash", "Opening dashboard");
        overlay.open();
    }

    function close() {
        MatusLogger.log("Dash", "Closing dashboard");
        overlay.close();
    }

    function toggle() {
        overlay.toggle();
    }

    anchors.fill: parent

    // Panel overlay anchored to the clock widget's bar section
    BarPopout {
        id: overlay

        bar: root.bar
        toggleWidgetId: "clock"
        popupWidth: home.implicitWidth + Theming.panelPadding * 2
        popupHeight: Math.min(home.implicitHeight + Theming.panelPadding * 2, maxHeight)
        contentHeight: popupHeight
        onCloseRequested: root.close()
        onCloseFinished: root.closeFinished()

        // Home view: nav rail + asymmetric container grid
        DashboardHome {
            id: home

            isOpen: overlay.isOpen
            anchors.fill: parent
            anchors.margins: Theming.panelPadding
        }
    }
}

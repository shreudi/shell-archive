import QtQuick
import qs.Core
import qs.Modules.Bar.Popout

// Dashboard popout: wide multi-view panel opened from the bar clock widget.
// The active view drives the outer size — BarPopout morphs width and height
// around view switches (see its dynamic-size Behaviors).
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
        toggleWithView("home", null);
    }

    function toggleWithView(viewIndexOrName, anchorWidget) {
        const targetView = viewIndexOrName || "home";
        const viewMap = {
            "home": 0,
            "weather": 1,
            "clock": 2,
            "notes": 3,
            "translate": 4
        };
        const idx = typeof targetView === "number" ? targetView : (viewMap[targetView] ?? 0);

        if (anchorWidget && bar) {
            overlay.anchorSection = bar.getSectionForWidgetItem(anchorWidget);
        } else if (bar) {
            const widgetId = idx === 1 ? "weather" : "clock";
            overlay.anchorSection = bar.getSectionForWidget(widgetId);
        }

        if (overlay.isOpen) {
            if (content.activeIndex === idx) {
                overlay.close();
            } else {
                content.selectView(idx);
            }
        } else {
            content.selectView(idx);
            overlay.open();
        }
    }

    anchors.fill: parent

    // Panel overlay anchored to the triggering bar section
    BarPopout {
        id: overlay

        bar: root.bar
        // Outer size follows the active view's footprint (implicit sizes stay
        // live under anchors.fill) — height is floored at the nav rail height
        // by DashboardContent's RowLayout and capped at maxHeight
        popupWidth: content.implicitWidth + Theming.panelPadding * 2
        popupHeight: Math.min(content.implicitHeight + Theming.panelPadding * 2, root.maxHeight)
        contentHeight: popupHeight
        onCloseRequested: root.close()
        onCloseFinished: {
            content.closeSession();
            root.closeFinished();
        }

        // Nav rail + active view
        DashboardContent {
            id: content

            isOpen: overlay.isOpen
            bar: root.bar
            anchors.fill: parent
            anchors.margins: Theming.panelPadding
        }
    }
}

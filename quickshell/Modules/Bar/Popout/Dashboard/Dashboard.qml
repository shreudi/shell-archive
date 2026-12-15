import QtQuick
import qs.Core
import qs.Modules.Bar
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
    property var _pendingActionCallback: null

    signal closeFinished

    // --- Functions ---
    function open() {
        MatusLogger.log("Dash", "Opening dashboard")
        overlay.open()
    }

    function close() {
        MatusLogger.log("Dash", "Closing dashboard")
        overlay.close()
    }

    function dispatchAfterClose(actionFn) {
        if (!actionFn)
            return
        if (overlay.isOpen) {
            root._pendingActionCallback = actionFn
            root.close()
        } else {
            actionFn()
        }
    }

    function toggle() {
        toggleWithView("home", null)
    }

    function toggleWithView(viewIndexOrName, anchorWidget) {
        const idx = content.viewIndex(viewIndexOrName || "home")

        if (overlay.isOpen) {
            if (content.activeIndex === idx) {
                overlay.close()
            } else {
                content.selectView(idx)
            }
        } else {
            content.selectView(idx)
            overlay.open()
        }
    }

    anchors.fill: parent

    // Big panel overlay: middle bar section, or screen top-center when the bar is vertical.
    BarPopout {
        id: overlay

        positionMode: (root.bar && root.bar.geometry && root.bar.geometry.isVertical) ? BarPopout.PositionMode.EdgeAnchoredTop : BarPopout.PositionMode.Centered
        // Vertical Dashboard is top-anchored, not bar-anchored: own Float/Connected
        connectedMode: (root.bar && root.bar.geometry && root.bar.geometry.isVertical) ? (MatusConfig.bar.dashboard.mode === "connected") : (MatusConfig.appearance.popoutMode === "connected")
        fixedMiddlePan: true
        bar: root.bar
        popupWidth: content.implicitWidth + Theming.panelPadding * 2
        popupHeight: Math.min(content.implicitHeight + Theming.panelPadding * 2, root.maxHeight)
        contentHeight: popupHeight
        onCloseRequested: root.close()
        onCloseFinished: {
            content.closeSession()
            const callback = root._pendingActionCallback
            root._pendingActionCallback = null
            if (callback)
                Qt.callLater(callback)
            root.closeFinished()
        }

        // Active view + rail on the right (island host forces showNav:false)
        DashboardContent {
            id: content

            isOpen: overlay.isOpen
            bar: root.bar
            maxHeight: root.maxHeight
            showNav: MatusConfig.bar.dashboard.showNav
            anchors.fill: parent
            onFocusRequested: {
                if (overlay.isOpen)
                    root.close()
            }
            onDispatchAfterCloseRequested: fn => root.dispatchAfterClose(fn)
            anchors.margins: Theming.panelPadding
        }
    }
}

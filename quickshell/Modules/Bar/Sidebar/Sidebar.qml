pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Modules.Bar

// Edge-docked Sidebar host: renders the Control Center as a panel docked to the
// right screen edge by default (or left edge when status bar is on the right),
// supporting float, waterdrop, and hugging/connected modes.
Item {
    id: root

    // --- Public API ---
    property var bar: MatusOverlays.barContent
    property var hubToggleFn: null
    property bool settingsOpen: false
    property bool isOpen: false

    // Marker for MatusOverlays
    readonly property bool isSidebar: true
    readonly property bool isOverlay: true
    readonly property bool isPopout: false
    readonly property string toggleWidgetId: "controlCenterToggle"

    // Width scales with paddingMultiplier
    readonly property int configuredWidth: (MatusConfig.sidebar && MatusConfig.sidebar.width) ? MatusConfig.sidebar.width : 420
    readonly property int sidebarWidth: Math.min(Math.round(configuredWidth * Theming.paddingMultiplier), screenWidth - Math.round(60 * Theming.paddingMultiplier))
    readonly property int filletSize: Theming.bulgeSize

    // --- Screen & Geometry State ---
    readonly property var screen: bar && bar.screen ? bar.screen : null
    readonly property int screenWidth: screen ? screen.width : 1920
    readonly property int screenHeight: screen ? screen.height : 1080

    // Mode determination: waterdrop -> waterdrop, connected -> hugging, otherwise float
    readonly property string effectiveMode: {
        if (bar && bar.geometry) {
            if (bar.geometry.isWaterdrop)
                return "waterdrop"
            if (bar.geometry.isHugging)
                return "hugging"
        }
        return "float"
    }
    readonly property bool isFloat: effectiveMode === "float"
    readonly property bool isWaterdrop: effectiveMode === "waterdrop"
    readonly property bool isHugging: effectiveMode === "hugging"
    readonly property bool isConnected: !isFloat

    // Clearances derived from status bar
    readonly property int frameInset: bar && bar.geometry ? bar.geometry.frameInset : 0
    readonly property int barThickness: bar && bar.geometry ? bar.geometry.thickness : 0
    readonly property bool isBarTop: bar && bar.geometry ? (bar.geometry.orientation === BarGeometry.Orientation.Horizontal && bar.geometry.edge === BarGeometry.Edge.Start) : true
    readonly property bool isBarBottom: bar && bar.geometry ? (bar.geometry.orientation === BarGeometry.Orientation.Horizontal && bar.geometry.edge === BarGeometry.Edge.End) : false
    readonly property bool isBarRight: bar && bar.geometry ? (bar.geometry.orientation === BarGeometry.Orientation.Vertical && bar.geometry.edge === BarGeometry.Edge.End) : (MatusConfig.bar.position === "right")
    readonly property bool isLeft: isBarRight

    readonly property real cornerRadiusTL: isLeft ? (isFloat ? Theming.radiusLg : 0) : ((isFloat || isWaterdrop) ? Theming.radiusLg : 0)
    readonly property real cornerRadiusBL: isLeft ? (isFloat ? Theming.radiusLg : 0) : ((isFloat || isWaterdrop) ? Theming.radiusLg : 0)
    readonly property real cornerRadiusTR: isLeft ? ((isFloat || isWaterdrop) ? Theming.radiusLg : 0) : (isFloat ? Theming.radiusLg : 0)
    readonly property real cornerRadiusBR: isLeft ? ((isFloat || isWaterdrop) ? Theming.radiusLg : 0) : (isFloat ? Theming.radiusLg : 0)

    readonly property real topClearance: {
        if (isFloat)
            return (isBarTop ? ((bar && bar.geometry ? bar.geometry.endPos : 0) + Theming.barPadding) : (frameInset + Theming.barPadding))
        if (isHugging)
            return isBarTop ? (bar && bar.geometry ? bar.geometry.endPos : 0) : frameInset
        // waterdrop: centered vertically
        return Math.round((screenHeight - panelHeight) / 2)
    }

    readonly property real bottomClearance: {
        if (isFloat)
            return (isBarBottom ? (screenHeight - (bar && bar.geometry ? bar.geometry.startPos : screenHeight) + Theming.barPadding) : (frameInset + Theming.barPadding))
        if (isHugging)
            return isBarBottom ? (screenHeight - (bar && bar.geometry ? bar.geometry.startPos : screenHeight)) : frameInset
        return topClearance
    }

    readonly property real edgeMargin: isFloat ? (frameInset + Theming.barPadding) : 0
    readonly property real leftMargin: isLeft ? edgeMargin : 0
    readonly property real rightMargin: !isLeft ? edgeMargin : 0

    readonly property real panelHeight: {
        if (isWaterdrop)
            return Math.min(screenHeight - 120, Math.round(screenHeight * 0.88))
        return Math.max(300, screenHeight - topClearance - bottomClearance)
    }

    readonly property real panelY: isWaterdrop ? Math.round((screenHeight - panelHeight) / 2) : topClearance

    // --- Animation State ---
    property real revealProgress: 0
    property bool popupRegistered: false
    property var pendingActionCallback: null

    // --- Background Geometry (exposed for SidebarBackground in ShellBackgrounds) ---
    readonly property real bgWidth: {
        if (isFloat)
            return sidebarWidth
        if (isHugging)
            return (sidebarWidth + filletSize) * revealProgress
        // waterdrop
        return sidebarWidth * revealProgress
    }
    readonly property real bgHeight: isWaterdrop ? (panelHeight + 2 * filletSize) : panelHeight
    readonly property real bgY: isWaterdrop ? (panelY - filletSize) : panelY
    readonly property real bgX: {
        if (isLeft) {
            if (isFloat)
                return -sidebarWidth + (sidebarWidth + leftMargin) * revealProgress
            return 0
        }
        if (isFloat)
            return screenWidth - (sidebarWidth + rightMargin) * revealProgress
        return screenWidth - bgWidth
    }

    // Parallax pan contract (right-edge docked panel, or left-edge docked when isLeft)
    readonly property bool fixedMiddlePan: false
    readonly property real parallaxPanX: isLeft ? ((sidebarWidth + leftMargin) / 2) : (screenWidth - (sidebarWidth + rightMargin) / 2)

    // --- Signals ---
    signal closeRequested
    signal closeFinished

    // --- Functions ---
    function registerPopup() {
        if (!popupRegistered) {
            popupRegistered = true
            MatusOverlays.activePopups++
        }
    }

    function unregisterPopup() {
        if (popupRegistered) {
            popupRegistered = false
            MatusOverlays.activePopups = Math.max(0, MatusOverlays.activePopups - 1)
        }
    }

    function open() {
        if (MatusPolkitService.isActive || isOpen)
            return

        // Mutual exclusion: close other active overlays
        if (MatusOverlays.activeOverlay && MatusOverlays.activeOverlay !== root)
            MatusOverlays.activeOverlay.close()

        MatusOverlays.activeOverlay = root
        registerPopup()

        clickScrim.visible = true
        contentHost.visible = true
        isOpen = true
        revealProgress = 1

        Qt.callLater(() => {
            mainContent.forceActiveFocus()
        })
    }

    function close() {
        if (!isOpen)
            return
        isOpen = false
        revealProgress = 0
    }

    function dispatchAfterClose(actionFn) {
        if (!actionFn)
            return
        if (isOpen) {
            pendingActionCallback = actionFn
            close()
        } else {
            actionFn()
        }
    }

    function toggle() {
        isOpen ? close() : open()
    }

    function openToPage(index) {
        if (MatusPolkitService.isActive)
            return
        if (!isOpen)
            open()
        mainContent.goToPage(index)
    }

    // Toggle semantics targeted at one view: close when that view is already showing
    function toggleToPage(index) {
        if (isOpen && mainContent.currentPage === index)
            close()
        else
            openToPage(index)
    }

    function finishClose() {
        if (isOpen)
            return
        contentHost.visible = false
        clickScrim.visible = false
        unregisterPopup()
        if (MatusOverlays.activeOverlay === root)
            MatusOverlays.activeOverlay = null

        const callback = root.pendingActionCallback
        root.pendingActionCallback = null
        if (callback) {
            Qt.callLater(callback)
        }

        mainContent.resetPage()
        root.closeFinished()
    }

    Component.onDestruction: {
        unregisterPopup()
        if (MatusOverlays.activeOverlay === root)
            MatusOverlays.activeOverlay = null
    }

    anchors.fill: parent

    onCloseRequested: root.close()

    Behavior on revealProgress {
        NumberAnimation {
            duration: !root.isOpen ? MatusMotion.durationNormal : MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: !root.isOpen ? MatusMotion.curveStandardDecel : MatusMotion.curveDefaultSpatial
            onRunningChanged: {
                if (!running && !root.isOpen)
                    root.finishClose()
            }
        }
    }

    // --- Child Objects ---

    // Click-outside catcher
    Item {
        id: clickScrim

        visible: false
        anchors.fill: parent

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    // Interactive content container
    Item {
        id: contentHost

        visible: false
        x: root.isLeft ? (-root.sidebarWidth + (root.sidebarWidth + root.leftMargin) * root.revealProgress) : (root.screenWidth - (root.sidebarWidth + root.rightMargin) * root.revealProgress)
        y: root.panelY
        width: root.sidebarWidth
        height: root.panelHeight
        clip: !root.isFloat

        // Full hover sink to prevent velocity tracker corruption (Gotchas §14)
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onClicked: function (event) {
                mainContent.forceActiveFocus()
                event.accepted = true
            }
        }

        ClippingRectangle {
            id: contentSlot

            anchors.fill: parent
            color: "transparent"
            clip: true
            topLeftRadius: root.cornerRadiusTL
            topRightRadius: root.cornerRadiusTR
            bottomLeftRadius: root.cornerRadiusBL
            bottomRightRadius: root.cornerRadiusBR

            SidebarContent {
                id: mainContent

                anchors.fill: parent
                bar: root.bar
                effectiveMode: root.effectiveMode
                isLeft: root.isLeft
                hubToggleFn: root.hubToggleFn
                settingsOpen: root.settingsOpen
                isOpen: root.isOpen
                onCloseRequested: root.closeRequested()
                onDispatchAfterCloseRequested: fn => root.dispatchAfterClose(fn)
            }
        }
    }
}

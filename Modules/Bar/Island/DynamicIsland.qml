pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Bar.Popout.Dashboard

// Dynamic Island component for the Status Bar:
// Rest state presents dynamic text-based widgets (OSD / Media / transient
// Workspaces / Clock).
// Hovering or clicking expands/morphs the island into the Dashboard panel.
// An active polkit request auto-morphs the island into the inline
// IslandPolkitAuth prompt, taking priority over both rest and dashboard states.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property bool expanded: false

    // --- Local State ---
    property bool popupRegistered: false
    // Inline polkit authentication: auto-opens on request (never via hover/click)
    readonly property bool authActive: MatusPolkitService.isActive
    // Inline session power grid: opens via the shared power-menu entry points
    // (shortcut / Control Center) when the island bar is active — the island
    // owns the session menu, the centered modal serves non-island bar styles
    property bool powerActive: false
    // Keyboard focus intent: the HyprlandFocusGrab only engages once the user
    // actually clicks (island pill or a widget toggle) — a mere hover-open must
    // not silently steal keyboard focus from the focused app. Polkit auth is
    // the exception: it engages the grab immediately (a password prompt must
    // be typeable without a prior click).
    property bool keyboardEngaged: false
    readonly property bool isHomeView: dashboardContent ? dashboardContent.activeIndex === 0 : true
    readonly property bool isHovered: islandHoverHandler.hovered || (expanded && contentHoverHandler.hovered)

    // --- Layout & Geometry ---
    readonly property real compactHeight: root.bar ? (root.bar.isIslandNotch ? root.bar.contentHeight : Theming.barHeight) : Theming.barHeight
    // While the flash is up it owns the width — the hidden rest pill's width
    // must not pin the island via max() when it happens to be wider
    readonly property real compactWidth: wsLayer.active ? Math.max(Math.round(180 * Theming.paddingMultiplier), wsLayer.implicitWidth) : Math.max(Math.round(180 * Theming.paddingMultiplier), restState.implicitWidth)
    readonly property real expandedWidth: dashboardContent.implicitWidth + Theming.panelPadding * 2
    readonly property real expandedHeight: Math.min(dashboardContent.implicitHeight + Theming.panelPadding * 2, root.bar && root.bar.screen ? Math.max(300, root.bar.screen.height - 80) : 480)
    readonly property real authWidth: authContent.implicitWidth + Theming.panelPadding * 2
    readonly property real authHeight: authContent.implicitHeight + Theming.panelPadding * 2
    readonly property real powerWidth: powerContent.implicitWidth + Theming.panelPadding * 2
    readonly property real powerHeight: powerContent.implicitHeight + Theming.panelPadding * 2
    readonly property real currentWidth: authActive ? authWidth : (powerActive ? powerWidth : (expanded ? expandedWidth : compactWidth))
    readonly property real currentHeight: authActive ? authHeight : (powerActive ? powerHeight : (expanded ? expandedHeight : compactHeight))

    // --- Animation State ---
    // Direction-dependent island morph
    property int morphDuration: MatusMotion.durationFastSpatial
    property var morphCurve: MatusMotion.curveStandard

    // --- Functions ---
    function registerPopup() {
        if (!popupRegistered) {
            popupRegistered = true;
            MatusOverlays.activePopups++;
        }
    }

    function unregisterPopup() {
        if (popupRegistered) {
            popupRegistered = false;
            MatusOverlays.activePopups = Math.max(0, MatusOverlays.activePopups - 1);
        }
    }

    function open() {
        if (powerActive)
            closePower();
        if (MatusOverlays.activeOverlay && MatusOverlays.activeOverlay !== root)
            MatusOverlays.activeOverlay.close();
        MatusOverlays.activeOverlay = root;
        registerPopup();
        openTimer.stop();
        closeTimer.stop();
        expanded = true;
    }

    function close() {
        if (MatusOverlays.activeOverlay === root)
            MatusOverlays.activeOverlay = null;
        unregisterPopup();
        openTimer.stop();
        closeTimer.stop();
        expanded = false;
        keyboardEngaged = false;
        powerActive = false;
        root.morphDuration = MatusMotion.durationDefaultSpatial;
        root.morphCurve = MatusMotion.curveDefaultSpatial;
        dashboardContent.closeSession();
    }

    // Session grid morph: claims popup registration + keyboard focus like the
    // auth prompt (it is clicked/shortcut-opened, never hover-opened)
    function openPower() {
        if (authActive)
            return;
        if (expanded)
            close();
        if (MatusOverlays.activeOverlay && MatusOverlays.activeOverlay !== root)
            MatusOverlays.activeOverlay.close();
        MatusOverlays.activeOverlay = root;
        registerPopup();
        openTimer.stop();
        closeTimer.stop();
        keyboardEngaged = true;
        root.morphDuration = MatusMotion.durationFastSpatial;
        root.morphCurve = MatusMotion.curveStandard;
        powerActive = true;
    }

    function closePower() {
        if (!powerActive)
            return;
        root.close();
    }

    function toggle() {
        if (expanded)
            root.close();
        else
            root.open();
    }

    function toggleWithView(viewIndexOrName) {
        const idx = dashboardContent.viewIndex(viewIndexOrName || "home");

        keyboardEngaged = true;

        if (expanded) {
            if (dashboardContent.activeIndex === idx) {
                root.close();
            } else {
                dashboardContent.selectView(idx);
            }
        } else {
            root.open();
            dashboardContent.selectView(idx);
        }
    }

    width: currentWidth
    height: currentHeight

    onExpandedChanged: {
        // dont overshoot on expand
        root.morphDuration = expanded ? MatusMotion.durationFastSpatial : MatusMotion.durationDefaultSpatial;
        root.morphCurve = expanded ? MatusMotion.curveStandard : MatusMotion.curveDefaultSpatial;
        if (expanded) {
            Qt.callLater(() => {
                focusCatcher.forceActiveFocus();
            });
        }
    }

    onIsHoveredChanged: {
        if (authActive || powerActive)
            return;

        if (isHovered) {
            closeTimer.stop();
            if (!expanded)
                openTimer.restart();
        } else {
            openTimer.stop();
            // Only auto-close on hover out when in Home view (sub-views stay open until Esc or click-outside)
            if (expanded && root.isHomeView)
                closeTimer.restart();
        }
    }

    // Auth morph: closes the dashboard if open, claims popup registration
    // (drops the shell input mask + engages keyboardFocus OnDemand) and focuses
    // the password field. Reverting releases all of it.
    onAuthActiveChanged: {
        if (authActive) {
            if (powerActive)
                closePower();
            if (expanded)
                close();
            registerPopup();
            keyboardEngaged = true;
            openTimer.stop();
            closeTimer.stop();
            // Auth grows the island like an expand with same no-overshoot rule
            root.morphDuration = MatusMotion.durationFastSpatial;
            root.morphCurve = MatusMotion.curveStandard;
        } else {
            unregisterPopup();
            keyboardEngaged = false;
            root.morphDuration = MatusMotion.durationDefaultSpatial;
            root.morphCurve = MatusMotion.curveDefaultSpatial;
        }
    }

    Component.onDestruction: {
        if (MatusOverlays.activeOverlay === root)
            MatusOverlays.activeOverlay = null;
        unregisterPopup();
    }

    // Raw curve/duration per direction
    Behavior on width {
        NumberAnimation {
            duration: root.morphDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.morphCurve
        }
    }

    Behavior on height {
        NumberAnimation {
            duration: root.morphDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.morphCurve
        }
    }

    // Hover delay timers
    Timer {
        id: openTimer

        interval: 150
        onTriggered: root.open()
    }

    Timer {
        id: closeTimer

        interval: 250
        onTriggered: {
            if (!root.isHovered && root.isHomeView && !root.authActive && !root.powerActive)
                root.close();
        }
    }

    // External Dashboard trigger listener
    Connections {
        function onToggleDashboard(view, anchorWidget) {
            if (root.bar && root.bar.isIsland)
                root.toggleWithView(view || "home");
        }

        function onTogglePowerMenu() {
            if (root.bar && root.bar.isIsland) {
                if (root.powerActive)
                    root.closePower();
                else
                    root.openPower();
            }
        }

        target: MatusOverlays
    }

    // Input focus grabber: routes compositor keyboard focus to the island once
    // the user has clicked into it (keyboardEngaged) — hover-open alone never grabs.
    HyprlandFocusGrab {
        active: root.authActive || root.powerActive || (root.expanded && root.keyboardEngaged)
        windows: (root.bar && root.bar.shellPanel) ? [root.bar.shellPanel] : []
        onCleared: {
            // Auth stays open on outside clicks — a password prompt must not
            // cancel itself on a stray click; only explicit Cancel/Esc ends it.
            // The power grid closes like the dashboard: outside click ends it.
            if ((root.expanded && !root.authActive) || root.powerActive)
                root.close();
        }
    }

    // Island background shape (pill / notch) — rendered behind content
    IslandBackground {
        bar: root.bar
        expanded: root.expanded || root.authActive || root.powerActive
        maxWidth: Math.max(root.expandedWidth, root.authWidth, root.powerWidth)
        maxHeight: Math.max(root.expandedHeight, root.authHeight, root.powerHeight)
        morphCurve: root.morphCurve
        z: 0
    }

    // Clipped viewport container: keeps content within the morphing silhouette;
    // frosted while a content crossfade (expand/close/auth) is mid-flight
    FrostMorph {
        id: islandViewport

        // Content opacity crossfades double as the frost clock: both the
        // flash-in and flash-out directions pulse the viewport frost exactly
        // like the dashboard/auth swaps. ws counts as settled content (1 when
        // visible) so the viewport never frosts for its whole TTL
        progress: Math.max(restState.opacity, dashboardContent.opacity, authContent.opacity, powerContent.opacity, wsLayer.opacity)

        anchors.fill: parent
        clip: true
        z: 1

        HoverHandler {
            id: contentHoverHandler
        }

        // Focus and Escape key catcher
        Item {
            id: focusCatcher

            anchors.fill: parent
            focus: root.expanded

            Keys.onEscapePressed: event => {
                root.close();
                event.accepted = true;
            }
        }

        // Rest state pill: dynamic text widgets
        IslandRestState {
            id: restState

            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            height: root.compactHeight
            isHovered: root.isHovered
            expanded: root.expanded
            opacity: (root.expanded || root.authActive || root.powerActive || wsLayer.active) ? 0 : 1
            visible: opacity > 0.01

            HoverHandler {
                id: islandHoverHandler
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.keyboardEngaged = true;
                    root.toggle();
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Transient workspace flash: takes the island center on workspace
        // switches, declared above the rest pill so pager cells stay clickable
        IslandWorkspaces {
            id: wsLayer

            anchors.centerIn: parent
            suppressed: root.expanded || root.authActive || root.powerActive

            // Flash morphs stay snappy regardless of the last dashboard/auth
            // morph direction, grow with the fast spatial pair, settle back
            // with the default one (same pairing as expand/close)
            onActiveChanged: {
                root.morphDuration = wsLayer.active ? MatusMotion.durationFastSpatial : MatusMotion.durationDefaultSpatial;
                root.morphCurve = wsLayer.active ? MatusMotion.curveStandard : MatusMotion.curveDefaultSpatial;
            }
        }

        // Expanded state: Dashboard content
        DashboardContent {
            id: dashboardContent

            anchors.fill: parent
            anchors.margins: Theming.panelPadding
            isOpen: root.expanded
            bar: root.bar
            showNav: false
            opacity: root.expanded ? 1 : 0
            visible: opacity > 0.01

            onFocusRequested: root.close()

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Polkit auth prompt: island morphs into it automatically on request
        IslandPolkitAuth {
            id: authContent

            anchors.fill: parent
            anchors.margins: Theming.panelPadding
            isOpen: root.authActive
            opacity: root.authActive ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Session power grid: island morphs into it via the shared power-menu
        // entry points; closes on Esc, outside click, or a completed action
        IslandPowerMenu {
            id: powerContent

            anchors.fill: parent
            anchors.margins: Theming.panelPadding
            active: root.powerActive
            opacity: root.powerActive ? 1 : 0
            visible: opacity > 0.01

            onCloseRequested: root.closePower()

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }
    }
}

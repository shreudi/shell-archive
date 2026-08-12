import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Components.Overlays
import qs.Components.Visual
import qs.Modules.ControlCenter.Components as CCComp // scanner anchor: loaded dynamically via MatusDetailHost (IGNORE UNUSED IMPORTS)
import qs.Modules.ControlCenter.Widgets as CCWidgets // scanner anchor: detail panels loaded via MatusDetailHost (IGNORE UNUSED IMPORTS)

Item {
    id: root

    // --- Public API ---
    property var barWindow: null
    property var hubToggleFn: null
    property alias isOpen: overlay.isOpen

    // --- Layout & Geometry ---
    readonly property int popupWidth: 380
    readonly property int popupMaxMargin: 80
    property real collapsedContentHeight: 400
    // Headroom for detail-host expand overshoot during rapid crossfade.
    // See docs/ui/motion-and-shapes.md section 3.5.
    readonly property real detailCrossOvershootBuffer: Theming.panelPaddingLg * 4
    readonly property real sessionMaxHeight: Math.min(maxHeight, collapsedContentHeight + getDetailHeightForSection("network") + detailCrossOvershootBuffer + overlay.overshootBuffer)
    readonly property real maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - popupMaxMargin);
    }

    // --- Local State ---
    property string expandedSection: ""
    property string pendingAction: ""

    // Approximate detail viewport heights, sized to show a fixed number of rows.
    // Base values scale with paddingMultiplier (matching row heights inside each
    // detail widget); list margins (spacingSm + spacingSm + spacingMd) scale with
    // spacingMultiplier, so values are deliberately a touch generous — the
    // Flickable scrolls overflow, so exactness isn't critical.
    function getDetailHeightForSection(section) {
        // Reserve panelPadding*2 so a capped (short-screen) detail can't push
        // contentHeight past maxHeight and clip the floating surface bottom.
        var available = Math.max(100, maxHeight - collapsedContentHeight - Theming.panelPadding * 2);

        switch (section) {
        case "network":
        case "bluetooth":
            // ~3 rows + header (50px each) + list margins
            return Math.min(228 * Theming.paddingMultiplier, available);
        case "audioOutput":
        case "audioInput":
            // ~2 rows + header (rowHeight each) + list margins
            return Math.min(168 * Theming.paddingMultiplier, available);
        default:
            // ~3 rows + header (rowHeight each) + list margins
            return Math.min(220 * Theming.paddingMultiplier, available);
        }
    }

    function toggleExpand(section) {
        if (expandedSection === section) {
            expandedSection = "";
            MatusLogger.log("CC", section + " detail collapsed");
        } else {
            expandedSection = section;
            MatusLogger.log("CC", section + " detail expanded");
        }
    }

    function open() {
        MatusLogger.log("CC", "Opening control center");
        overlay.open();
    }

    function close() {
        MatusLogger.log("CC", "Closing control center");
        overlay.close();
        expandedSection = "";
    }

    function toggle() {
        overlay.toggle();
    }

    // Panel overlay with anchored positioning
    MatusAnchoredOverlay {
        id: overlay

        barWindow: root.barWindow
        toggleWidgetId: "controlCenterToggle"
        popupWidth: root.popupWidth
        popupHeight: root.sessionMaxHeight
        contentHeight: contentInner.implicitHeight + Theming.panelPadding * 2
        windowNamespace: "matushell:cc"
        onCloseRequested: root.close()
        // lock is the only action that waits for closeFinished: the CC surface
        // must be fully unmapped before WlSessionLock runs its screen copy, or
        // the lock background snapshots CC mid-close. Power and Hub use
        // open-after-close timers instead (no screen-copy concern).
        onCloseFinished: {
            if (root.pendingAction === "lock") {
                root.pendingAction = "";
                Qt.callLater(function () {
                    Hyprland.dispatch("hl.dsp.global('matushell:lock')");
                });
            }
        }

        // Main content column
        Column {
            id: contentInner

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.panelPadding
            spacing: Theming.spacingMd
            focus: true
            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_Escape) {
                    if (root.expandedSection !== "")
                        root.expandedSection = "";
                    else
                        root.close();
                    event.accepted = true;
                }
            }

            // User profile and session actions
            UserSection {
                width: parent.width
                onCloseRequested: root.close()
                onLockRequested: {
                    root.pendingAction = "lock";
                    root.close();
                }
                onPowerRequested: {
                    root.close();
                    powerOpenTimer.restart();
                }
            }

            // Connectivity status toggles and dropdowns
            ConnectivitySection {
                width: parent.width
                detailHeightForSection: root.getDetailHeightForSection
                expandedSection: root.expandedSection
                barWindow: root.barWindow
                onExpandRequested: function (section) {
                    root.toggleExpand(section);
                }
            }

            // Audio and screen brightness controls
            MediaSection {
                width: parent.width
                detailHeightForSection: root.getDetailHeightForSection
                expandedSection: root.expandedSection
                onExpandRequested: function (section) {
                    root.toggleExpand(section);
                }
            }

            // Quick settings shortcut triggers
            QuickActions {
                width: parent.width
                // Wrapper defers the real hubToggleFn to hubOpenTimer so Hub opens
                // near the tail of CC's close animation rather than overlapping it.
                hubToggleFn: () => hubOpenTimer.restart()
                onCloseRequested: root.close()
            }
        }
    }

    // Track collapsed height for panel sizing
    Connections {
        function onImplicitHeightChanged() {
            if (root.expandedSection === "")
                heightUpdateTimer.restart();
        }

        target: contentInner
    }

    Timer {
        id: heightUpdateTimer

        interval: 200
        repeat: false
        onTriggered: {
            if (root.expandedSection === "" && contentInner)
                root.collapsedContentHeight = contentInner.implicitHeight;
        }
    }

    // Open-after-close timers: both fire past CC's ~150ms close
    // (motionDurationFastEffects) so the synchronous one-frame load jank lands
    // after CC is gone. PowerMenu additionally needs to clear MatusFocusGrab's
    // 50ms release window (no wasHeld re-grab dismissal). Hub tried
    // Loader.asynchronous but chunking a tree that large cost more total time
    // than the jank it avoided — sync + post-close timing is faster end-to-end.
    Timer {
        id: hubOpenTimer

        interval: 230
        repeat: false
        onTriggered: {
            if (root.hubToggleFn)
                root.hubToggleFn();
        }
    }

    Timer {
        id: powerOpenTimer

        interval: 230
        repeat: false
        onTriggered: MatusOverlays.togglePowerMenu()
    }
}

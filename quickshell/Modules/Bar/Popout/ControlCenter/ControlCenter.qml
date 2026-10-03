import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Modules.AreaPicker.ScreenRecorder
import qs.Modules.AreaPicker.ScreenSnip
import qs.Modules.Bar.Popout
import qs.Modules.Bar.Popout.ControlCenter.Details as CCDetails // scanner anchor: detail panels loaded via row innerContent (IGNORE UNUSED IMPORTS)

// Control center popout: BarPopout wrapper composing the user,
// connectivity, media, and quick-action sections. Preloaded (slow to load)
// inside ShellOverlays.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property var hubToggleFn: null
    property bool settingsOpen: false
    property alias isOpen: overlay.isOpen

    // --- Layout & Geometry ---
    readonly property int popupWidth: 380
    readonly property int popupMaxMargin: 80
    property real collapsedContentHeight: 400
    readonly property real maxHeight: !bar || !bar.screen ? 600 : Math.max(300, bar.screen.height - popupMaxMargin)
    // Headroom for detail-host expand overshoot during rapid crossfade.
    // See .agents/docs/ui/motion-and-shapes.md section 3.5.
    readonly property real detailCrossOvershootBuffer: Theming.panelPaddingLg * 4
    // Recording-row dead space parked in contentInner (1px floor + column gap above
    // it), eased out of the panel height — .agents/docs/ui/components.md §5.4 Pattern C.
    readonly property real recordingTrailingSlack: 1 + Theming.spacingMd * (1 - recordingHost.height / Math.max(1, recordingHost.effectiveDetailHeight))
    readonly property real sessionMaxHeight: Math.min(maxHeight, collapsedContentHeight + getDetailHeightForSection("network") + detailCrossOvershootBuffer + overlay.overshootBuffer)

    // --- Local State ---
    property string expandedSection: ""
    property string pendingAction: ""

    signal closeFinished

    // Approximate detail viewport heights, sized to show a fixed number of rows.
    // Base values scale with paddingMultiplier (50px rows/header inside each
    // detail); list margins scale with spacingMultiplier, so values are a touch
    // generous — the Flickable scrolls overflow, so exactness isn't critical.
    function getDetailHeightForSection(section) {
        // Reserve panelPadding*2 so a capped (short-screen) detail can't push
        // contentHeight past maxHeight and clip the floating surface bottom.
        const available = Math.max(100, maxHeight - collapsedContentHeight - Theming.panelPadding * 2);

        switch (section) {
        case "audioOutput":
        case "audioInput":
            // ~2 rows + header + list margins
            return Math.min(174 * Theming.paddingMultiplier, available);
        default:
            // network, bluetooth, and anything else: ~3 rows + header
            return Math.min(228 * Theming.paddingMultiplier, available);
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

    anchors.fill: parent

    // Panel overlay with anchored positioning
    BarPopout {
        id: overlay

        bar: root.bar
        toggleWidgetId: "controlCenterToggle"
        popupWidth: root.popupWidth
        popupHeight: root.sessionMaxHeight
        contentHeight: contentInner.implicitHeight + Theming.panelPadding * 2 - root.recordingTrailingSlack
        onCloseRequested: root.close()
        // lock is called only after the CC is closed, because the lock surface uses screencopy
        // and snapshots the screen, and looks weird if cc is mid close
        onCloseFinished: {
            if (root.pendingAction === "lock") {
                root.pendingAction = "";
                Qt.callLater(function () {
                    Hyprland.dispatch("hl.dsp.global('matushell:lock')");
                });
            } else if (root.pendingAction === "snip") {
                root.pendingAction = "";
                Qt.callLater(function () {
                    MatusOverlays.snipRequested(ScreenSnip.Mode.Region);
                });
            } else if (root.pendingAction === "record") {
                root.pendingAction = "";
                Qt.callLater(function () {
                    MatusOverlays.recordRequested(ScreenRecorder.Mode.Fullscreen);
                });
            }
            root.closeFinished();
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

            // Track collapsed height for panel sizing (debounced below)
            onImplicitHeightChanged: {
                if (root.expandedSection === "")
                    heightUpdateTimer.restart();
            }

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
                isOpen: root.isOpen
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
                holderOpen: root.isOpen
                bar: root.bar
                onExpandRequested: function (section) {
                    root.toggleExpand(section);
                }
            }

            // Audio and screen brightness controls
            MediaSection {
                width: parent.width
                revealActive: overlay.contentSpatialProgress >= 0.5 // start playing half way through open
                detailHeightForSection: root.getDetailHeightForSection
                expandedSection: root.expandedSection
                holderOpen: root.isOpen
                onExpandRequested: function (section) {
                    root.toggleExpand(section);
                }
            }

            // Quick settings shortcut triggers
            QuickActions {
                width: parent.width
                settingsOpen: root.settingsOpen
                // Settings defers the real hubToggleFn to hubOpenTimer so Hub
                // opens near the tail of CC's close animation rather than overlapping it.
                onSettingsRequested: {
                    root.close();
                    hubOpenTimer.restart();
                }
                onSnipRequested: {
                    root.pendingAction = "snip";
                    root.close();
                }
                onRecordRequested: {
                    root.pendingAction = "record";
                    root.close();
                }
            }

            // Recording controls
            Item {
                width: parent.width
                // +1px anti-snap floor — .agents/docs/ui/components.md §5.4 Pattern C
                height: recordingCol.implicitHeight + 1
                implicitHeight: height

                Column {
                    id: recordingCol

                    width: parent.width
                    spacing: 0

                    MatusDetailHost {
                        id: recordingHost

                        width: parent.width
                        expanded: MatusRecorderService.isRecording
                        detailHeight: Theming.rowHeightTall
                        holderOpen: root.isOpen
                        sourceComponent: RecordingSection {}
                    }
                }
            }
        }
    }

    Timer {
        id: heightUpdateTimer

        interval: 200
        repeat: false
        onTriggered: {
            if (root.expandedSection === "" && contentInner)
                root.collapsedContentHeight = contentInner.implicitHeight - root.recordingTrailingSlack;
        }
    }

    // Hub and Power have delay, waits a bit for CC to close before opening the other overlay, so they don't overlap.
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

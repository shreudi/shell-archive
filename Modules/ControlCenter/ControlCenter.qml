import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Components.Overlays
import qs.Components.Visual
import qs.Modules.ControlCenter.Components as CCComp // scanner anchor: loaded dynamically via MatusDetailHost (IGNORE UNUSED IMPORTS)
import qs.Modules.ControlCenter.Widgets as CCWidgets // scanner anchor: detail panels loaded via MatusDetailHost (IGNORE UNUSED IMPORTS)

Item {
    id: root

    property var barWindow: null
    property var settingsToggleFn: null
    property alias isOpen: overlay.isOpen
    readonly property int popupWidth: 380
    readonly property int popupMaxMargin: 80
    property string expandedSection: ""
    property string _pendingAction: ""
    property real _collapsedContentHeight: 400
    // Headroom for detail-host expand overshoot during rapid network<->bluetooth
    // crossfade. Expand uses motionCurveFastSpatial (spring, ~1.67 overshoot
    // control point) while collapse uses a plain curve, so rapid reversal spikes
    // both detail heights above steady state simultaneously. Without this the
    // bottom of the panel clips mid-crossfade. See docs/ui/motion-and-shapes.md section 3.5.
    readonly property real _detailCrossfadeBuffer: Theming.panelPadding * 2
    readonly property real _sessionMaxHeight: Math.min(_maxHeight, _collapsedContentHeight + _detailHeightForSection("network") + Theming.panelPadding * 2 + _detailCrossfadeBuffer + overlay.overshootBuffer)
    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - popupMaxMargin);
    }

    function _detailHeightForSection(section) {
        var available = Math.max(100, _maxHeight - _collapsedContentHeight);
        switch (section) {
        case "network":
        case "bluetooth":
            // Header (50*pad) + 3 device rows (50*pad) + margins/row-gaps, default scale
            return Math.min(228, available);
        case "audioOutput":
        case "audioInput":
            // Header (rowHeight) + 2 device rows (rowHeight) + margins/row-gaps, default scale
            return Math.min(168, available);
        default:
            return Math.min(250, available);
        }
    }

    function _toggleExpand(section) {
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

    MatusAnchoredOverlay {
        id: overlay

        barWindow: root.barWindow
        toggleWidgetId: "controlCenterToggle"
        popupWidth: root.popupWidth
        popupHeight: root._sessionMaxHeight
        contentHeight: contentInner.implicitHeight + Theming.panelPadding * 2
        windowNamespace: "matushell:cc"
        onCloseRequested: root.close()
        onCloseFinished: {
            if (root._pendingAction !== "") {
                const action = root._pendingAction;
                root._pendingAction = "";
                Qt.callLater(function () {
                    if (action === "lock")
                        Hyprland.dispatch("hl.dsp.global('matushell:lock')");
                });
            }
        }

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

            UserSection {
                width: parent.width
                onCloseRequested: root.close()
                onLockRequested: {
                    root._pendingAction = "lock";
                    root.close();
                }
            }

            MatusDivider {}

            ConnectivitySection {
                width: parent.width
                detailHeightForSection: root._detailHeightForSection
                expandedSection: root.expandedSection
                barWindow: root.barWindow
                onExpandRequested: function (section) {
                    root._toggleExpand(section);
                }
            }

            MatusDivider {}

            MediaSection {
                width: parent.width
                detailHeightForSection: root._detailHeightForSection
                expandedSection: root.expandedSection
                onExpandRequested: function (section) {
                    root._toggleExpand(section);
                }
            }

            MatusDivider {}

            QuickActions {
                width: parent.width
                settingsToggleFn: root.settingsToggleFn
                onCloseRequested: root.close()
            }
        }
    }

    // Reactively update the collapsed height when layout changes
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
                root._collapsedContentHeight = contentInner.implicitHeight;
        }
    }
}

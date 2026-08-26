pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Shapes
import qs.Modules.Bar.Popout
import qs.Modules.Bar.Popout.SystemMonitor.Components

// System resource popout behind the bar monitor rings: liquid-shape metric
// cards over a selectable sparkline fed by MatusResourceService histories.
// Loaded destroy-on-close inside ShellOverlays.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property alias isOpen: overlay.isOpen

    // --- Popup Geometry ---
    readonly property int popupWidth: Math.round(360 * Theming.paddingMultiplier)
    readonly property int popupMaxMargin: 80
    readonly property int verticalBuffer: Theming.panelPadding * 2 + overlay.overshootBuffer
    readonly property real maxHeight: !bar || !bar.screen ? 600 : Math.max(300, bar.screen.height - popupMaxMargin)
    readonly property real sessionMaxHeight: Math.min(maxHeight, estimateContentHeight() + verticalBuffer)

    // --- Layout Constants ---
    // Shared by the content layout and estimateContentHeight so the curtain
    // viewport never undersizes.
    readonly property int cardHeight: Math.round(148 * Theming.paddingMultiplier)
    readonly property int graphCanvasHeight: Math.round(92 * Theming.paddingMultiplier)

    // Graph card height when it defines its own row (temperature hidden).
    readonly property int graphMinHeight: Theming.spacingMd * 2 + Theming.fontSizeNormal + Theming.spacing + graphCanvasHeight

    // --- Local State ---
    property string selectedKey: "cpu"
    readonly property bool cpuWarning: MatusResourceService.cpuUsage >= MatusConfig.barMonitorCpuWarningThreshold
    readonly property bool memoryWarning: MatusResourceService.memUsage >= MatusConfig.barMonitorMemoryWarningThreshold
    readonly property bool tempWarning: MatusResourceService.cpuTemp >= MatusConfig.barMonitorTempWarningThreshold
    readonly property bool diskWarning: MatusResourceService.diskUsage >= MatusConfig.barMonitorDiskWarningThreshold

    // Selected-metric derivations for the graph card.
    readonly property color selectedAccent: accentFor(selectedKey)
    readonly property color selectedAccentOn: accentOnFor(selectedKey)
    readonly property string selectedLabel: labelFor(selectedKey)
    readonly property string selectedValueText: valueTextFor(selectedKey)
    readonly property var selectedHistory: historyFor(selectedKey)

    // Metrics enabled in bar config, in display order.
    readonly property var shownKeys: {
        var keys = [];
        if (MatusConfig.barMonitorShowCpu)
            keys.push("cpu");
        if (MatusConfig.barMonitorShowMemory)
            keys.push("memory");
        if (MatusConfig.barMonitorShowTemp)
            keys.push("temp");
        if (MatusConfig.barMonitorShowDisk)
            keys.push("disk");
        return keys;
    }

    signal closeFinished

    function open() {
        MatusLogger.log("Mon", "Opening system monitor panel");
        overlay.open();
    }

    function close() {
        MatusLogger.log("Mon", "Closing system monitor panel");
        overlay.close();
    }

    function toggle() {
        overlay.toggle();
    }

    function estimateContentHeight() {
        var h = Theming.panelPadding * 2;   // popout outer padding
        h += cardHeight;                    // usage cards row
        h += Theming.spacingMd;             // rows gap
        h += MatusConfig.barMonitorShowTemp ? cardHeight : graphMinHeight;  // temp + graph row
        return h;
    }

    function isWarning(key) {
        if (key === "cpu")
            return root.cpuWarning;
        if (key === "memory")
            return root.memoryWarning;
        if (key === "temp")
            return root.tempWarning;
        return root.diskWarning;
    }

    function baseAccentFor(key) {
        if (key === "memory")
            return Theming.secondary;
        if (key === "temp")
            return Theming.tertiary;
        return Theming.primary;
    }

    function baseAccentOnFor(key) {
        if (key === "memory")
            return Theming.secondaryOn;
        if (key === "temp")
            return Theming.tertiaryOn;
        return Theming.primaryOn;
    }

    function accentFor(key) {
        return root.isWarning(key) ? Theming.error : root.baseAccentFor(key);
    }

    function accentOnFor(key) {
        return root.isWarning(key) ? Theming.errorOn : root.baseAccentOnFor(key);
    }

    function labelFor(key) {
        if (key === "cpu")
            return "CPU Usage";
        if (key === "memory")
            return "Memory";
        if (key === "temp")
            return "CPU Temp";
        return "Disk";
    }

    function usageFor(key) {
        if (key === "cpu")
            return MatusResourceService.cpuUsage;
        if (key === "memory")
            return MatusResourceService.memUsage;
        if (key === "temp")
            return MatusResourceService.cpuTemp;
        return MatusResourceService.diskUsage;
    }

    function fillLevelFor(key) {
        return Math.max(0, Math.min(1, root.usageFor(key) / 100));
    }

    function valueTextFor(key) {
        return key === "temp" ? Math.round(root.usageFor(key)) + "°" : Math.round(root.usageFor(key)) + "%";
    }

    function historyFor(key) {
        if (key === "cpu")
            return MatusResourceService.cpuHistory;
        if (key === "memory")
            return MatusResourceService.memHistory;
        if (key === "temp")
            return MatusResourceService.tempHistory;
        return MatusResourceService.diskHistory;
    }

    // Memory card subtext: used/total GB from the service's meminfo parse.
    function memorySubtext() {
        if (MatusResourceService.memTotalMb <= 0)
            return "";
        return (MatusResourceService.memUsedMb / 1024).toFixed(1) + "/" + Math.round(MatusResourceService.memTotalMb / 1024) + " GB";
    }

    // Snap the selection forward when bar config hides the selected metric.
    function ensureValidSelection() {
        if (shownKeys.length > 0 && shownKeys.indexOf(selectedKey) < 0)
            selectedKey = shownKeys[0];
    }

    Component.onCompleted: ensureValidSelection()

    onShownKeysChanged: ensureValidSelection()

    anchors.fill: parent

    BarPopout {
        id: overlay

        bar: root.bar
        toggleWidgetId: "systemMonitor"
        popupWidth: root.popupWidth
        popupHeight: root.sessionMaxHeight
        contentHeight: contentInner.implicitHeight + Theming.panelPadding * 2
        fastOpen: true
        onCloseRequested: root.close()
        onCloseFinished: root.closeFinished()

        Column {
            id: contentInner

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.panelPadding
            spacing: Theming.spacingMd
            focus: true

            // Usage cards row: CPU, memory, disk
            RowLayout {
                width: parent.width
                spacing: Theming.spacingSm

                MetricCard {
                    visible: MatusConfig.barMonitorShowCpu
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    height: root.cardHeight
                    active: root.isOpen
                    label: root.labelFor("cpu")
                    valueText: root.valueTextFor("cpu")
                    fillLevel: root.fillLevelFor("cpu")
                    shape: MaterialShape.Shape.Gem
                    iconName: "monitoring"
                    accent: root.accentFor("cpu")
                    accentOn: root.accentOnFor("cpu")
                    onClicked: root.selectedKey = "cpu"
                }

                MetricCard {
                    visible: MatusConfig.barMonitorShowMemory
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    height: root.cardHeight
                    active: root.isOpen
                    label: root.labelFor("memory")
                    valueText: root.valueTextFor("memory")
                    subtext: root.memorySubtext()
                    fillLevel: root.fillLevelFor("memory")
                    shape: MaterialShape.Shape.Cookie4Sided
                    iconName: "memory_alt"
                    accent: root.accentFor("memory")
                    accentOn: root.accentOnFor("memory")
                    onClicked: root.selectedKey = "memory"
                }

                MetricCard {
                    visible: MatusConfig.barMonitorShowDisk
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    height: root.cardHeight
                    active: root.isOpen
                    label: root.labelFor("disk")
                    valueText: root.valueTextFor("disk")
                    fillLevel: root.fillLevelFor("disk")
                    shape: MaterialShape.Shape.ClamShell
                    iconName: "hard_drive"
                    accent: root.accentFor("disk")
                    accentOn: root.accentOnFor("disk")
                    onClicked: root.selectedKey = "disk"
                }
            }

            // Temperature + sparkline row
            RowLayout {
                width: parent.width
                spacing: Theming.spacingSm

                MetricCard {
                    visible: MatusConfig.barMonitorShowTemp
                    display: MetricCard.Display.Ring
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    height: root.cardHeight
                    active: root.isOpen
                    label: root.labelFor("temp")
                    valueText: root.valueTextFor("temp")
                    fillLevel: root.fillLevelFor("temp")
                    iconName: "thermostat"
                    accent: root.accentFor("temp")
                    accentOn: root.accentOnFor("temp")
                    onClicked: root.selectedKey = "temp"
                }

                // Sparkline card for the selected metric — stretches to the
                // temperature card's height when temp is shown.
                Rectangle {
                    id: graphCard

                    visible: root.shownKeys.length > 0
                    Layout.fillWidth: true
                    Layout.preferredWidth: 2
                    Layout.fillHeight: true
                    radius: Theming.radius
                    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)
                    implicitHeight: root.graphMinHeight

                    Column {
                        id: graphInner

                        anchors.fill: parent
                        anchors.margins: Theming.spacingMd
                        spacing: Theming.spacing

                        // Header: metric name left, live value right
                        Item {
                            id: graphHeader

                            width: parent.width
                            height: Math.max(graphTitle.implicitHeight, graphValue.implicitHeight)

                            Text {
                                id: graphTitle

                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.selectedLabel
                                color: Theming.surfaceVariantOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                font.variableAxes: Theming.fontAxesMedium
                            }

                            Text {
                                id: graphValue

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.selectedValueText
                                color: root.selectedAccent
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeLarger
                                font.variableAxes: Theming.fontAxesDemiBold
                            }
                        }

                        ResourceGraph {
                            width: parent.width
                            height: graphInner.height - graphHeader.height - graphInner.spacing
                            history: root.selectedHistory
                            lineColor: root.selectedAccent
                            fillColor: root.selectedAccent
                        }
                    }
                }
            }
        }
    }
}

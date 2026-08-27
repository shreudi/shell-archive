pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar.Popout
import qs.Modules.Bar.Popout.SystemMonitor.Components

// System resource popout behind the bar monitor rings: liquid-shape metric
// cards (CPU/memory/temperature top row, GPU usage bottom row) over a live
// scrolling network graph, fed by MatusResourceService, MatusGpuService and
// MatusNetworkUsageService. Loaded destroy-on-close inside ShellOverlays.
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

    // --- Local State ---
    readonly property bool cpuWarning: MatusResourceService.cpuUsage >= MatusConfig.barMonitorCpuWarningThreshold
    readonly property bool memoryWarning: MatusResourceService.memUsage >= MatusConfig.barMonitorMemoryWarningThreshold
    readonly property bool tempWarning: MatusResourceService.cpuTemp >= MatusConfig.barMonitorTempWarningThreshold
    readonly property bool gpuWarning: MatusGpuService.gpuUsage >= MatusConfig.barMonitorGpuWarningThreshold

    // Whether the top metric row renders anything at all.
    readonly property bool anyTopCard: MatusConfig.barMonitorShowCpu || MatusConfig.barMonitorShowMemory || MatusConfig.barMonitorShowTemp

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
        if (root.anyTopCard)
            h += root.cardHeight;           // CPU/memory/temperature cards row
        h += Theming.spacingMd;             // rows gap
        h += root.cardHeight;               // GPU + network row
        return h;
    }

    function isWarning(key) {
        if (key === "cpu")
            return root.cpuWarning;
        if (key === "memory")
            return root.memoryWarning;
        if (key === "temp")
            return root.tempWarning;
        return root.gpuWarning;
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
        return "GPU Usage";
    }

    function usageFor(key) {
        if (key === "cpu")
            return MatusResourceService.cpuUsage;
        if (key === "memory")
            return MatusResourceService.memUsage;
        if (key === "temp")
            return MatusResourceService.cpuTemp;
        return MatusGpuService.gpuUsage;
    }

    function fillLevelFor(key) {
        return Math.max(0, Math.min(1, root.usageFor(key) / 100));
    }

    function valueTextFor(key) {
        return key === "temp" ? Math.round(root.usageFor(key)) + "°" : Math.round(root.usageFor(key)) + "%";
    }

    // Memory card subtext: used/total GB from the service's meminfo parse.
    function memorySubtext() {
        if (MatusResourceService.memTotalMb <= 0)
            return "";
        return (MatusResourceService.memUsedMb / 1024).toFixed(1) + "/" + Math.round(MatusResourceService.memTotalMb / 1024) + " GB";
    }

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

            // Usage cards row: CPU, memory, CPU temperature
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
                }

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
                }
            }

            // GPU usage + live network graph row
            RowLayout {
                width: parent.width
                spacing: Theming.spacingSm

                MetricCard {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    height: root.cardHeight
                    active: root.isOpen
                    label: root.labelFor("gpu")
                    valueText: root.valueTextFor("gpu")
                    fillLevel: root.fillLevelFor("gpu")
                    shape: MaterialShape.Shape.Slanted
                    iconName: "developer_board"
                    accent: root.accentFor("gpu")
                    accentOn: root.accentOnFor("gpu")
                }

                // Live throughput card (caelestia performance-dashboard
                // NetworkCard port): dual-line scrolling graph, current
                // rates, session totals in the header.
                Rectangle {
                    id: networkCard

                    // --- Local State ---
                    // Dynamic axis: floored at 1 KB/s, growing to the larger
                    // direction peak; smoothMax eases toward the target.
                    property real targetMax: 1024
                    property real smoothMax: targetMax

                    function retargetAxis() {
                        var peak = 1024;
                        var down = MatusNetworkUsageService.downHistory;
                        for (var i = 0; i < down.length; i++)
                            peak = Math.max(peak, down[i]);
                        var up = MatusNetworkUsageService.upHistory;
                        for (var j = 0; j < up.length; j++)
                            peak = Math.max(peak, up[j]);
                        targetMax = peak;
                    }

                    Layout.fillWidth: true
                    Layout.preferredWidth: 2
                    height: root.cardHeight
                    radius: Theming.radius
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

                    Connections {
                        function onDownHistoryChanged() {
                            networkCard.retargetAxis();
                            slideAnim.restart();
                        }

                        target: MatusNetworkUsageService
                    }

                    Behavior on smoothMax {
                        NumberAnimation {
                            duration: Theming.motionDurationDefaultEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveDefaultEffects
                        }
                    }

                    // Scrolls the graph left by one sample step per tick,
                    // exactly synced to the service's poll interval.
                    NumberAnimation {
                        id: slideAnim

                        target: netGraph
                        property: "slideProgress"
                        from: 0
                        to: 1
                        duration: MatusNetworkUsageService.pollIntervalMs
                        easing.type: Easing.Linear
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theming.spacingMd
                        spacing: Theming.spacing

                        // Header: title left, session totals right
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theming.spacingSm

                            MatusIcon {
                                text: "swap_vert"
                                color: Theming.primary
                                font.pixelSize: Theming.iconSizeSm
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Network"
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmaller
                                font.variableAxes: Theming.fontAxesMedium
                            }

                            MatusIcon {
                                text: "download"
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.pixelSize: Theming.fontSizeSmaller
                            }

                            Text {
                                text: MatusNetworkUsageService.formatBytes(MatusNetworkUsageService.downloadTotal)
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallest
                            }

                            MatusIcon {
                                text: "upload"
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.pixelSize: Theming.fontSizeSmaller
                            }

                            Text {
                                text: MatusNetworkUsageService.formatBytes(MatusNetworkUsageService.uploadTotal)
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallest
                            }
                        }

                        // Graph area with the collecting-data placeholder
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            NetworkGraph {
                                id: netGraph

                                anchors.fill: parent
                                upHistory: MatusNetworkUsageService.upHistory
                                downHistory: MatusNetworkUsageService.downHistory
                                historyLength: MatusNetworkUsageService.historySize
                                maxValue: networkCard.smoothMax
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: MatusNetworkUsageService.downHistory.length < 2
                                text: "Collecting data..."
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallest
                            }
                        }

                        // Download row: live rate
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theming.spacingSm

                            MatusIcon {
                                text: "download"
                                color: Theming.tertiary
                                font.pixelSize: Theming.iconSizeSm
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Download"
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmaller
                            }

                            Text {
                                text: MatusNetworkUsageService.formatBytesRate(MatusNetworkUsageService.downloadSpeed)
                                color: Theming.tertiary
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmaller
                                font.variableAxes: Theming.fontAxesDemiBold
                            }
                        }

                        // Upload row: live rate
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theming.spacingSm

                            MatusIcon {
                                text: "upload"
                                color: Theming.secondary
                                font.pixelSize: Theming.iconSizeSm
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Upload"
                                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmaller
                            }

                            Text {
                                text: MatusNetworkUsageService.formatBytesRate(MatusNetworkUsageService.uploadSpeed)
                                color: Theming.secondary
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmaller
                                font.variableAxes: Theming.fontAxesDemiBold
                            }
                        }
                    }
                }
            }
        }
    }
}

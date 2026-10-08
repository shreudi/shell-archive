pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Material 3 Expressive System Resources widget: CPU, RAM, GPU, Disk, and Battery
// stat cards with full-card fluid wave fills, smooth linear levels, and integrated
// bottom-left morphing M3 shape fills with adaptive contrast and per-card Hub visibility toggles.
Item {
    id: root

    // --- Public API ---
    property bool vertical: false
    property string cardType: ""
    property string style: MatusConfig.backgroundWidgets.resources.style || "glass"
    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: !root.isMaterial && !root.isBlur

    // --- Screen & Canvas Coordinate Tracking (for real-time blur wallpaper alignment) ---
    readonly property real screenWidth: root.Window.window ? root.Window.window.width : Screen.width
    readonly property real screenHeight: root.Window.window ? root.Window.window.height : Screen.height
    readonly property real canvasX: {
        const p1 = root.parent;
        const p2 = p1 ? p1.parent : null;
        const p3 = p2 ? p2.parent : null;
        const p4 = p3 ? p3.parent : null;
        return (p4 ? p4.x : 0) + (p3 ? p3.x : 0) + (p2 ? p2.x : 0) + (p1 ? p1.x : 0) + root.x;
    }
    readonly property real canvasY: {
        const p1 = root.parent;
        const p2 = p1 ? p1.parent : null;
        const p3 = p2 ? p2.parent : null;
        const p4 = p3 ? p3.parent : null;
        return (p4 ? p4.y : 0) + (p3 ? p3.y : 0) + (p2 ? p2.y : 0) + (p1 ? p1.y : 0) + root.y;
    }

    // --- Layout & Dimensions ---
    readonly property real cardSpacing: Math.round(12 * Theming.spacingMultiplier)
    readonly property real cardHeight: Math.round(136 * Theming.paddingMultiplier)
    readonly property real cardWidth: (root.vertical && root.cardType === "") ? Math.round(140 * Theming.paddingMultiplier) : Math.round(132 * Theming.paddingMultiplier)

    // --- Warning Thresholds ---
    readonly property bool cpuWarning: MatusResourceService.cpuUsage >= MatusConfig.bar.widgets.monitors.cpuWarningThreshold || (MatusResourceService.cpuTemp >= MatusConfig.bar.widgets.monitors.tempWarningThreshold && MatusResourceService.cpuTemp > 0)
    readonly property bool memWarning: MatusResourceService.memUsage >= MatusConfig.bar.widgets.monitors.memoryWarningThreshold
    readonly property bool gpuWarning: MatusGpuService.gpuAvailable && (MatusGpuService.gpuUsage >= MatusConfig.bar.widgets.monitors.gpuWarningThreshold || (MatusGpuService.gpuTemp >= MatusConfig.bar.widgets.monitors.gpuTempWarningThreshold && MatusGpuService.gpuTemp > 0))

    // --- Animation State ---
    readonly property bool isWaveMode: (MatusConfig.backgroundWidgets.resources.fillMode ?? "wave") === "wave"
    readonly property bool isShapeMode: (MatusConfig.backgroundWidgets.resources.fillMode ?? "wave") === "shape"
    property real phase: 0
    property bool animationsReady: false

    // --- Helper Functions ---
    function getDiskSubtitle() {
        var total = MatusResourceService.diskTotalGb;
        if (total <= 0)
            return "Storage";
        var totalStr = total >= 900 ? (total / 1024).toFixed(1) + " TB" : Math.round(total) + " GB";
        return MatusResourceService.diskUsedGb.toFixed(1) + " / " + totalStr;
    }

    function getMemorySubtitle() {
        if (MatusResourceService.memTotalMb <= 0)
            return "Memory";
        return (MatusResourceService.memUsedMb / 1024).toFixed(1) + " / " + Math.round(MatusResourceService.memTotalMb / 1024) + " GB";
    }

    function getBatterySubtitle() {
        if (!MatusBatteryService.isPresent)
            return "AC Power (Desktop)";
        if (MatusBatteryService.isCharging)
            return "Charging";
        if (MatusBatteryService.status !== "" && MatusBatteryService.status !== "Unknown")
            return MatusBatteryService.status;
        return "Battery Level";
    }

    function cleanGpuName(rawName) {
        if (!rawName || rawName.trim() === "")
            return "Graphics";
        var name = rawName.trim();
        name = name.replace(/^NVIDIA\s+GeForce\s+/i, "");
        name = name.replace(/^NVIDIA\s+/i, "");
        name = name.replace(/^AMD\s+Radeon\s+/i, "");
        name = name.replace(/^AMD\s+/i, "");
        name = name.replace(/^Intel(?:\(R\))?\s+(?:Arc(?:\(TM\))?\s+)?/i, "");
        name = name.replace(/\s+Graphics$/i, "");
        name = name.replace(/\s+Corporation$/i, "");
        return name.trim() !== "" ? name.trim() : rawName.trim();
    }

    function getGpuSubtitle() {
        if (!MatusGpuService.gpuAvailable)
            return "Not Available";
        return cleanGpuName(MatusGpuService.gpuName);
    }

    Component.onCompleted: {
        Qt.callLater(() => {
            root.animationsReady = true;
        });
    }

    onVerticalChanged: {
        if (root.isShapeMode && root.animationsReady) {
            var activeGrid = presetLoader.item;
            if (activeGrid && activeGrid.children) {
                for (let i = 0; i < activeGrid.children.length; i++) {
                    let child = activeGrid.children[i];
                    if (child && child.shapeRotationAngle !== undefined) {
                        child.shapeRotationAngle = (child.shapeRotationAngle === 0) ? 16 : ((child.shapeRotationAngle > 0) ? -16 : 16);
                    }
                }
            }
        }
    }

    // --- Geometry Bindings ---
    implicitWidth: root.cardType !== "" ? root.cardWidth : (presetLoader.item ? presetLoader.item.implicitWidth : root.cardWidth)
    implicitHeight: root.cardType !== "" ? root.cardHeight : (presetLoader.item ? presetLoader.item.implicitHeight : root.cardHeight)
    width: implicitWidth
    height: implicitHeight

    // Shared single phase ticker across all cards (only runs when wave animations are active)
    FrameAnimation {
        running: root.visible && root.isWaveMode
        onTriggered: root.phase += 0.04 * frameTime * 60
    }

    // Dynamic preset loader: Glass vs Solid Material vs Frosted Bokeh Blur
    Loader {
        id: presetLoader

        anchors.fill: parent
        sourceComponent: {
            if (root.isMaterial)
                return materialContainer;
            if (root.isBlur)
                return blurContainer;
            return glassContainer;
        }
    }

    // =========================================================================
    // Ambient Glass Backdrop Container (100% frozen and untouched)
    // =========================================================================
    Component {
        id: glassContainer

        // Card grid: dynamic row or column adapting to enabled card count
        Grid {
            id: grid

            columns: root.cardType !== "" ? 1 : (root.vertical ? 1 : 10)
            rows: root.cardType !== "" ? 1 : (root.vertical ? 10 : 1)
            spacing: root.cardType !== "" ? 0 : root.cardSpacing

            // CPU Metric Card
            LiquidResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "cpu") : MatusConfig.backgroundWidgets.resources.showCpu
                title: "CPU"
                headerMetric: MatusResourceService.cpuTemp > 0 ? MatusResourceService.cpuTemp + "°C" : "CPU"
                subtitle: MatusResourceService.cpuTemp > 0 ? "CPU • " + MatusResourceService.cpuTemp + "°C" : "Processor Load"
                iconName: "memory"
                shapePreset: "Gem"
                shapePool: [MaterialShape.Shape.Gem, MaterialShape.Shape.Sunny, MaterialShape.Shape.PuffyDiamond, MaterialShape.Shape.Diamond, MaterialShape.Shape.Cookie6Sided]
                valuePercent: MatusResourceService.cpuUsage
                isWarning: root.cpuWarning
                accentColor: Theming.primary
                accentOn: Theming.primaryOn
                containerColor: Theming.primaryContainer
            }

            // RAM Metric Card
            LiquidResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "ram") : MatusConfig.backgroundWidgets.resources.showRam
                title: "RAM"
                headerMetric: (MatusResourceService.memUsedMb / 1024).toFixed(1) + " GB"
                subtitle: root.getMemorySubtitle()
                iconName: "memory_alt"
                shapePreset: "Cookie4Sided"
                shapePool: [MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.PuffyDiamond, MaterialShape.Shape.Gem]
                valuePercent: MatusResourceService.memUsage
                isWarning: root.memWarning
                accentColor: Theming.secondary
                accentOn: Theming.secondaryOn
                containerColor: Theming.secondaryContainer
            }

            // GPU Metric Card
            LiquidResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "gpu") : MatusConfig.backgroundWidgets.resources.showGpu
                title: "GPU"
                headerMetric: MatusGpuService.gpuTemp > 0 ? MatusGpuService.gpuTemp + "°C" : (MatusGpuService.gpuAvailable ? "GPU" : "N/A")
                subtitle: root.getGpuSubtitle()
                iconName: "developer_board"
                shapePreset: "Slanted"
                shapePool: [MaterialShape.Shape.Slanted, MaterialShape.Shape.Diamond, MaterialShape.Shape.Gem, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided]
                valuePercent: MatusGpuService.gpuUsage
                isWarning: root.gpuWarning
                accentColor: Theming.tertiary
                accentOn: Theming.tertiaryOn
                containerColor: Theming.tertiaryContainer
            }

            // Storage / Disk Metric Card
            LiquidResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "disk") : MatusConfig.backgroundWidgets.resources.showDisk
                title: "Disk"
                headerMetric: MatusResourceService.diskTotalGb >= 900 ? (MatusResourceService.diskTotalGb / 1024).toFixed(1) + " TB" : Math.round(MatusResourceService.diskTotalGb) + " GB"
                subtitle: root.getDiskSubtitle()
                iconName: "storage"
                shapePreset: "Cookie6Sided"
                shapePool: [MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Diamond, MaterialShape.Shape.Gem]
                valuePercent: MatusResourceService.diskUsage
                isWarning: MatusResourceService.diskUsage >= 90
                accentColor: Theming.tertiary
                accentOn: Theming.tertiaryOn
                containerColor: Theming.tertiaryContainer
            }

            // Battery Metric Card
            LiquidResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "battery") : MatusConfig.backgroundWidgets.resources.showBattery
                title: "Battery"
                headerMetric: {
                    if (!MatusBatteryService.isPresent)
                        return "AC";
                    return MatusBatteryService.isCharging ? "CHG" : MatusBatteryService.percentage + "%";
                }
                subtitle: root.getBatterySubtitle()
                iconName: {
                    if (!MatusBatteryService.isPresent)
                        return "power";
                    if (MatusBatteryService.isCharging)
                        return "battery_charging_full";
                    if (MatusBatteryService.percentage <= 20)
                        return "battery_alert";
                    if (MatusBatteryService.percentage <= 50)
                        return "battery_4_bar";
                    return "battery_full";
                }
                shapePreset: "Heart"
                shapePool: [MaterialShape.Shape.Heart, MaterialShape.Shape.Sunny, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Gem]
                valuePercent: MatusBatteryService.isPresent ? MatusBatteryService.percentage : 100
                isWarning: MatusBatteryService.isPresent && !MatusBatteryService.isCharging && MatusBatteryService.percentage <= 15
                accentColor: Theming.primary
                accentOn: Theming.primaryOn
                containerColor: Theming.primaryContainer
            }
        }
    }

    // =========================================================================
    // Solid Material 3 Backdrop Container (Pure flat surface, zero borders)
    // =========================================================================
    Component {
        id: materialContainer

        // Card grid: dynamic row or column adapting to enabled card count
        Grid {
            id: matGrid

            columns: root.cardType !== "" ? 1 : (root.vertical ? 1 : 10)
            rows: root.cardType !== "" ? 1 : (root.vertical ? 10 : 1)
            spacing: root.cardType !== "" ? 0 : root.cardSpacing

            // CPU Metric Card
            MaterialResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "cpu") : MatusConfig.backgroundWidgets.resources.showCpu
                title: "CPU"
                headerMetric: MatusResourceService.cpuTemp > 0 ? MatusResourceService.cpuTemp + "°C" : "CPU"
                subtitle: MatusResourceService.cpuTemp > 0 ? "CPU • " + MatusResourceService.cpuTemp + "°C" : "Processor Load"
                iconName: "memory"
                shapePreset: "Gem"
                shapePool: [MaterialShape.Shape.Gem, MaterialShape.Shape.Sunny, MaterialShape.Shape.PuffyDiamond, MaterialShape.Shape.Diamond, MaterialShape.Shape.Cookie6Sided]
                valuePercent: MatusResourceService.cpuUsage
                isWarning: root.cpuWarning
                accentColor: Theming.primary
                accentOn: Theming.primaryOn
                containerColor: Theming.primaryContainer
            }

            // RAM Metric Card
            MaterialResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "ram") : MatusConfig.backgroundWidgets.resources.showRam
                title: "RAM"
                headerMetric: (MatusResourceService.memUsedMb / 1024).toFixed(1) + " GB"
                subtitle: root.getMemorySubtitle()
                iconName: "memory_alt"
                shapePreset: "Cookie4Sided"
                shapePool: [MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.PuffyDiamond, MaterialShape.Shape.Gem]
                valuePercent: MatusResourceService.memUsage
                isWarning: root.memWarning
                accentColor: Theming.secondary
                accentOn: Theming.secondaryOn
                containerColor: Theming.secondaryContainer
            }

            // GPU Metric Card
            MaterialResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "gpu") : MatusConfig.backgroundWidgets.resources.showGpu
                title: "GPU"
                headerMetric: MatusGpuService.gpuTemp > 0 ? MatusGpuService.gpuTemp + "°C" : (MatusGpuService.gpuAvailable ? "GPU" : "N/A")
                subtitle: root.getGpuSubtitle()
                iconName: "developer_board"
                shapePreset: "Slanted"
                shapePool: [MaterialShape.Shape.Slanted, MaterialShape.Shape.Diamond, MaterialShape.Shape.Gem, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided]
                valuePercent: MatusGpuService.gpuUsage
                isWarning: root.gpuWarning
                accentColor: Theming.tertiary
                accentOn: Theming.tertiaryOn
                containerColor: Theming.tertiaryContainer
            }

            // Storage / Disk Metric Card
            MaterialResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "disk") : MatusConfig.backgroundWidgets.resources.showDisk
                title: "Disk"
                headerMetric: MatusResourceService.diskTotalGb >= 900 ? (MatusResourceService.diskTotalGb / 1024).toFixed(1) + " TB" : Math.round(MatusResourceService.diskTotalGb) + " GB"
                subtitle: root.getDiskSubtitle()
                iconName: "storage"
                shapePreset: "Cookie6Sided"
                shapePool: [MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Diamond, MaterialShape.Shape.Gem]
                valuePercent: MatusResourceService.diskUsage
                isWarning: MatusResourceService.diskUsage >= 90
                accentColor: Theming.tertiary
                accentOn: Theming.tertiaryOn
                containerColor: Theming.tertiaryContainer
            }

            // Battery Metric Card
            MaterialResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "battery") : MatusConfig.backgroundWidgets.resources.showBattery
                title: "Battery"
                headerMetric: {
                    if (!MatusBatteryService.isPresent)
                        return "AC";
                    return MatusBatteryService.isCharging ? "CHG" : MatusBatteryService.percentage + "%";
                }
                subtitle: root.getBatterySubtitle()
                iconName: {
                    if (!MatusBatteryService.isPresent)
                        return "power";
                    if (MatusBatteryService.isCharging)
                        return "battery_charging_full";
                    if (MatusBatteryService.percentage <= 20)
                        return "battery_alert";
                    if (MatusBatteryService.percentage <= 50)
                        return "battery_4_bar";
                    return "battery_full";
                }
                shapePreset: "Heart"
                shapePool: [MaterialShape.Shape.Heart, MaterialShape.Shape.Sunny, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Gem]
                valuePercent: MatusBatteryService.isPresent ? MatusBatteryService.percentage : 100
                isWarning: MatusBatteryService.isPresent && !MatusBatteryService.isCharging && MatusBatteryService.percentage <= 15
                accentColor: Theming.primary
                accentOn: Theming.primaryOn
                containerColor: Theming.primaryContainer
            }
        }
    }

    // =========================================================================
    // Liquid Frosted Blur Backdrop Container
    // =========================================================================
    Component {
        id: blurContainer

        // Card grid: dynamic row or column adapting to enabled card count
        Grid {
            id: blurGrid

            columns: root.cardType !== "" ? 1 : (root.vertical ? 1 : 10)
            rows: root.cardType !== "" ? 1 : (root.vertical ? 10 : 1)
            spacing: root.cardType !== "" ? 0 : root.cardSpacing

            // CPU Metric Card
            BlurResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "cpu") : MatusConfig.backgroundWidgets.resources.showCpu
                title: "CPU"
                headerMetric: MatusResourceService.cpuTemp > 0 ? MatusResourceService.cpuTemp + "°C" : "CPU"
                subtitle: MatusResourceService.cpuTemp > 0 ? "CPU • " + MatusResourceService.cpuTemp + "°C" : "Processor Load"
                iconName: "memory"
                shapePreset: "Gem"
                shapePool: [MaterialShape.Shape.Gem, MaterialShape.Shape.Sunny, MaterialShape.Shape.PuffyDiamond, MaterialShape.Shape.Diamond, MaterialShape.Shape.Cookie6Sided]
                valuePercent: MatusResourceService.cpuUsage
                isWarning: root.cpuWarning
                accentColor: Theming.primary
                accentOn: Theming.primaryOn
                containerColor: Theming.primaryContainer
            }

            // RAM Metric Card
            BlurResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "ram") : MatusConfig.backgroundWidgets.resources.showRam
                title: "RAM"
                headerMetric: (MatusResourceService.memUsedMb / 1024).toFixed(1) + " GB"
                subtitle: root.getMemorySubtitle()
                iconName: "memory_alt"
                shapePreset: "Cookie4Sided"
                shapePool: [MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.PuffyDiamond, MaterialShape.Shape.Gem]
                valuePercent: MatusResourceService.memUsage
                isWarning: root.memWarning
                accentColor: Theming.secondary
                accentOn: Theming.secondaryOn
                containerColor: Theming.secondaryContainer
            }

            // GPU Metric Card
            BlurResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "gpu") : MatusConfig.backgroundWidgets.resources.showGpu
                title: "GPU"
                headerMetric: MatusGpuService.gpuTemp > 0 ? MatusGpuService.gpuTemp + "°C" : (MatusGpuService.gpuAvailable ? "GPU" : "N/A")
                subtitle: root.getGpuSubtitle()
                iconName: "developer_board"
                shapePreset: "Slanted"
                shapePool: [MaterialShape.Shape.Slanted, MaterialShape.Shape.Diamond, MaterialShape.Shape.Gem, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided]
                valuePercent: MatusGpuService.gpuUsage
                isWarning: root.gpuWarning
                accentColor: Theming.tertiary
                accentOn: Theming.tertiaryOn
                containerColor: Theming.tertiaryContainer
            }

            // Storage / Disk Metric Card
            BlurResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "disk") : MatusConfig.backgroundWidgets.resources.showDisk
                title: "Disk"
                headerMetric: MatusResourceService.diskTotalGb >= 900 ? (MatusResourceService.diskTotalGb / 1024).toFixed(1) + " TB" : Math.round(MatusResourceService.diskTotalGb) + " GB"
                subtitle: root.getDiskSubtitle()
                iconName: "storage"
                shapePreset: "Cookie6Sided"
                shapePool: [MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Diamond, MaterialShape.Shape.Gem]
                valuePercent: MatusResourceService.diskUsage
                isWarning: MatusResourceService.diskUsage >= 90
                accentColor: Theming.tertiary
                accentOn: Theming.tertiaryOn
                containerColor: Theming.tertiaryContainer
            }

            // Battery Metric Card
            BlurResourceCard {
                visible: root.cardType !== "" ? (root.cardType === "battery") : MatusConfig.backgroundWidgets.resources.showBattery
                title: "Battery"
                headerMetric: {
                    if (!MatusBatteryService.isPresent)
                        return "AC";
                    return MatusBatteryService.isCharging ? "CHG" : MatusBatteryService.percentage + "%";
                }
                subtitle: root.getBatterySubtitle()
                iconName: {
                    if (!MatusBatteryService.isPresent)
                        return "power";
                    if (MatusBatteryService.isCharging)
                        return "battery_charging_full";
                    if (MatusBatteryService.percentage <= 20)
                        return "battery_alert";
                    if (MatusBatteryService.percentage <= 50)
                        return "battery_4_bar";
                    return "battery_full";
                }
                shapePreset: "Heart"
                shapePool: [MaterialShape.Shape.Heart, MaterialShape.Shape.Sunny, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Gem]
                valuePercent: MatusBatteryService.isPresent ? MatusBatteryService.percentage : 100
                isWarning: MatusBatteryService.isPresent && !MatusBatteryService.isCharging && MatusBatteryService.percentage <= 15
                accentColor: Theming.primary
                accentOn: Theming.primaryOn
                containerColor: Theming.primaryContainer
            }
        }
    }

    // Material 3 Expressive Liquid Resource Card with dual-tone contrast and wave/linear/shape modes
    component LiquidResourceCard: Item {
        id: card

        // --- Public API ---
        property string title: ""
        property string headerMetric: ""
        property string subtitle: ""
        property string iconName: ""
        property string shapePreset: "Circle"
        property var shapePool: []
        property real valuePercent: 0
        property bool isWarning: false
        property color accentColor: Theming.primary
        property color accentOn: Theming.primaryOn
        property color containerColor: Theming.primaryContainer

        // --- Local State ---
        readonly property real targetFill: Math.max(0.04, Math.min(0.98, card.valuePercent / 100))
        property real fillLevel: targetFill
        readonly property real cornerRadius: Math.round(26 * Theming.paddingMultiplier)
        readonly property real badgeSize: Math.round(28 * Theming.paddingMultiplier)
        readonly property real iconSize: Math.round(15 * Theming.paddingMultiplier)
        readonly property real targetAmplitude: root.isWaveMode ? Math.round(4 * Theming.paddingMultiplier) : 0
        property real currentAmplitude: targetAmplitude
        readonly property color activeWaveColor: card.isWarning ? Theming.error : card.accentColor
        readonly property color activeOnColor: card.isWarning ? Theming.errorOn : card.accentOn
        readonly property color activeCardBg: card.isWarning ? Theming.withAlpha(Theming.errorContainer, 0.45) : Theming.withAlpha(Theming.surfaceContainer, 0.85)

        // Shape morphing pool index & rotation
        readonly property int targetPoolIndex: {
            if (!card.shapePool || card.shapePool.length === 0)
                return 0;
            var binSize = 100 / card.shapePool.length;
            var rawIdx = Math.floor(Math.abs(card.valuePercent) / Math.max(1, binSize));
            return Math.max(0, Math.min(card.shapePool.length - 1, rawIdx));
        }
        property int currentPoolIndex: targetPoolIndex
        property real shapeRotationAngle: 0
        readonly property int currentShapePresetInt: getShapeFromPool(card.currentPoolIndex)

        // --- Helper Functions ---
        function getShapeFromPool(idx) {
            if (card.shapePool && card.shapePool.length > 0) {
                var safeIdx = Math.max(0, Math.min(card.shapePool.length - 1, idx));
                return card.shapePool[safeIdx];
            }
            return MaterialShape.Shape.Circle;
        }

        onTargetPoolIndexChanged: {
            if (card.currentPoolIndex !== card.targetPoolIndex) {
                card.currentPoolIndex = card.targetPoolIndex;
                if (root.isShapeMode) {
                    card.shapeRotationAngle = (card.shapeRotationAngle === 0) ? 16 : ((card.shapeRotationAngle > 0) ? -16 : 0);
                }
            }
        }

        implicitWidth: root.cardWidth
        implicitHeight: root.cardHeight
        width: implicitWidth
        height: implicitHeight

        // Smooth spatial gliding and morphing when orientation changes (vertical <-> horizontal)
        Behavior on x {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        Behavior on y {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        Behavior on width {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationNormal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        Behavior on height {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationNormal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        // Smooth wave height transition on resource value updates
        Behavior on fillLevel {
            NumberAnimation {
                duration: MatusMotion.scaledMs(450)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }
        }

        // Smooth wave amplitude transition when toggling between Wave and Linear modes
        Behavior on currentAmplitude {
            NumberAnimation {
                duration: MatusMotion.scaledMs(350)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }
        }

        // Base container surface
        Rectangle {
            anchors.fill: parent
            radius: card.cornerRadius
            color: card.activeCardBg
            border.width: 1
            border.color: Theming.withAlpha(card.isWarning ? Theming.error : card.accentColor, 0.18)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
            Behavior on border.color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Integrated bottom-left M3 shape blob (active in Shape mode, clipped to card corners)
        ClippingRectangle {
            visible: root.isShapeMode
            anchors.fill: parent
            radius: card.cornerRadius
            color: "transparent"

            MaterialShape {
                id: bgShape

                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.leftMargin: -Math.round(20 * Theming.paddingMultiplier)
                anchors.bottomMargin: -Math.round(20 * Theming.paddingMultiplier)
                implicitSize: Math.round((70 + 96 * card.fillLevel) * Theming.paddingMultiplier)
                shape: card.currentShapePresetInt
                color: card.isWarning ? Theming.withAlpha(Theming.error, 0.35 + 0.35 * card.fillLevel) : Theming.withAlpha(card.accentColor, 0.22 + 0.45 * card.fillLevel)
                transform: Rotation {
                    origin.x: bgShape.width / 2
                    origin.y: bgShape.height / 2
                    angle: card.shapeRotationAngle

                    Behavior on angle {
                        NumberAnimation {
                            duration: MatusMotion.scaledMs(600)
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveExpressiveDecel
                        }
                    }
                }

                Behavior on implicitSize {
                    NumberAnimation {
                        duration: MatusMotion.scaledMs(500)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveStandardDecel
                    }
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Live GPU-accelerated liquid wave fill (single shader pass, rounded-rect SDF masked, active in Wave & Linear modes)
        ShaderEffect {
            property real itemWidth: width
            property real itemHeight: height
            property real fill: card.fillLevel
            property real phase: root.phase
            property real amplitude: card.currentAmplitude
            property real cornerRadius: card.cornerRadius
            property color colorWave: card.activeWaveColor

            visible: !root.isShapeMode
            anchors.fill: parent
            blending: true
            fragmentShader: Qt.resolvedUrl("../../../../Shaders/qsb/liquidband.frag.qsb")

            onStatusChanged: {
                if (status === ShaderEffect.Error)
                    MatusLogger.error("LiqCard", "LiquidResourceCard shader error: " + log);
            }
        }

        // Dry / unsubmerged content layer (always active, positioned consistently across all modes)
        Item {
            id: dryContent

            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)

            // Top Header: Shape Badge
            Item {
                id: dryBadge

                anchors.left: parent.left
                anchors.top: parent.top
                width: card.badgeSize
                height: card.badgeSize

                MaterialShape {
                    anchors.fill: parent
                    shapeString: card.shapePreset
                    color: Theming.withAlpha(card.activeWaveColor, 0.18)

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: card.iconName
                    font.pixelSize: card.iconSize
                    fill: 1
                    color: card.activeWaveColor

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }
            }

            // Top Header: Title
            MatusText {
                anchors.left: dryBadge.right
                anchors.leftMargin: Theming.spacingSm
                anchors.verticalCenter: dryBadge.verticalCenter
                text: card.title
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
                color: Theming.surfaceOn
            }

            // Top Header: Secondary Metric
            MatusText {
                anchors.right: parent.right
                anchors.verticalCenter: dryBadge.verticalCenter
                text: card.headerMetric
                size: Theming.fontSizeSmallest
                weight: MatusText.Weight.Medium
                color: Theming.withAlpha(Theming.surfaceOn, 0.7)
            }

            // Big Percentage Value
            MatusText {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: drySubtitle.top
                anchors.bottomMargin: Math.round(2 * Theming.spacingMultiplier)
                text: Math.round(card.valuePercent) + "%"
                size: Theming.fontSizeDisplay
                axes: ({
                        "wght": 900,
                        "wdth": 105
                    })
                color: Theming.surfaceOn
            }

            // Subtitle
            MatusText {
                id: drySubtitle

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                text: card.subtitle
                size: Theming.fontSizeSmallest
                weight: MatusText.Weight.Regular
                color: Theming.withAlpha(Theming.surfaceOn, 0.65)
                elide: Text.ElideRight
            }
        }

        // Submerged content layer (clipped to liquid level, active in Wave & Linear modes for AAA contrast)
        Item {
            id: liquidClip

            visible: !root.isShapeMode
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            clip: true
            height: Math.round(card.height * card.fillLevel)

            Item {
                y: liquidClip.height - card.height
                width: card.width
                height: card.height

                Item {
                    anchors.fill: parent
                    anchors.margins: Math.round(14 * Theming.paddingMultiplier)

                    // Top Header (Submerged): Shape Badge
                    Item {
                        id: submergedBadge

                        anchors.left: parent.left
                        anchors.top: parent.top
                        width: card.badgeSize
                        height: card.badgeSize

                        MaterialShape {
                            anchors.fill: parent
                            shapeString: card.shapePreset
                            color: Theming.withAlpha(card.activeOnColor, 0.25)
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            text: card.iconName
                            font.pixelSize: card.iconSize
                            fill: 1
                            color: card.activeOnColor
                        }
                    }

                    // Top Header (Submerged): Title
                    MatusText {
                        anchors.left: submergedBadge.right
                        anchors.leftMargin: Theming.spacingSm
                        anchors.verticalCenter: submergedBadge.verticalCenter
                        text: card.title
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.DemiBold
                        color: card.activeOnColor
                    }

                    // Top Header (Submerged): Secondary Metric
                    MatusText {
                        anchors.right: parent.right
                        anchors.verticalCenter: submergedBadge.verticalCenter
                        text: card.headerMetric
                        size: Theming.fontSizeSmallest
                        weight: MatusText.Weight.Medium
                        color: Theming.withAlpha(card.activeOnColor, 0.85)
                    }

                    // Big Percentage Value (Submerged)
                    MatusText {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: submergedSubtitle.top
                        anchors.bottomMargin: Math.round(2 * Theming.spacingMultiplier)
                        text: Math.round(card.valuePercent) + "%"
                        size: Theming.fontSizeDisplay
                        axes: ({
                                "wght": 900,
                                "wdth": 105
                            })
                        color: card.activeOnColor
                    }

                    // Subtitle (Submerged)
                    MatusText {
                        id: submergedSubtitle

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        text: card.subtitle
                        size: Theming.fontSizeSmallest
                        weight: MatusText.Weight.Regular
                        color: Theming.withAlpha(card.activeOnColor, 0.8)
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    // Material 3 Expressive Solid Resource Card with flat surface and zero borders
    component MaterialResourceCard: Item {
        id: matCard

        // --- Public API ---
        property string title: ""
        property string headerMetric: ""
        property string subtitle: ""
        property string iconName: ""
        property string shapePreset: "Circle"
        property var shapePool: []
        property real valuePercent: 0
        property bool isWarning: false
        property color accentColor: Theming.primary
        property color accentOn: Theming.primaryOn
        property color containerColor: Theming.primaryContainer

        // --- Local State ---
        readonly property real targetFill: Math.max(0.04, Math.min(0.98, matCard.valuePercent / 100))
        property real fillLevel: targetFill
        readonly property real cornerRadius: Math.round(26 * Theming.paddingMultiplier)
        readonly property real badgeSize: Math.round(28 * Theming.paddingMultiplier)
        readonly property real iconSize: Math.round(15 * Theming.paddingMultiplier)
        readonly property real targetAmplitude: root.isWaveMode ? Math.round(4 * Theming.paddingMultiplier) : 0
        property real currentAmplitude: targetAmplitude
        readonly property color activeWaveColor: matCard.isWarning ? Theming.error : matCard.accentColor
        readonly property color activeOnColor: matCard.isWarning ? Theming.errorOn : matCard.accentOn
        readonly property color activeCardBg: matCard.isWarning ? Theming.errorContainer : Theming.surfaceContainer

        // Shape morphing pool index & rotation
        readonly property int targetPoolIndex: {
            if (!matCard.shapePool || matCard.shapePool.length === 0)
                return 0;
            var binSize = 100 / matCard.shapePool.length;
            var rawIdx = Math.floor(Math.abs(matCard.valuePercent) / Math.max(1, binSize));
            return Math.max(0, Math.min(matCard.shapePool.length - 1, rawIdx));
        }
        property int currentPoolIndex: targetPoolIndex
        property real shapeRotationAngle: 0
        readonly property int currentShapePresetInt: getShapeFromPool(matCard.currentPoolIndex)

        // --- Helper Functions ---
        function getShapeFromPool(idx) {
            if (matCard.shapePool && matCard.shapePool.length > 0) {
                var safeIdx = Math.max(0, Math.min(matCard.shapePool.length - 1, idx));
                return matCard.shapePool[safeIdx];
            }
            return MaterialShape.Shape.Circle;
        }

        onTargetPoolIndexChanged: {
            if (matCard.currentPoolIndex !== matCard.targetPoolIndex) {
                matCard.currentPoolIndex = matCard.targetPoolIndex;
                if (root.isShapeMode) {
                    matCard.shapeRotationAngle = (matCard.shapeRotationAngle === 0) ? 16 : ((matCard.shapeRotationAngle > 0) ? -16 : 0);
                }
            }
        }

        implicitWidth: root.cardWidth
        implicitHeight: root.cardHeight
        width: implicitWidth
        height: implicitHeight

        // Smooth spatial gliding and morphing when orientation changes (vertical <-> horizontal)
        Behavior on x {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        Behavior on y {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        Behavior on width {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationNormal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        Behavior on height {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationNormal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        // Smooth wave height transition on resource value updates
        Behavior on fillLevel {
            NumberAnimation {
                duration: MatusMotion.scaledMs(450)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }
        }

        // Smooth wave amplitude transition when toggling between Wave and Linear modes
        Behavior on currentAmplitude {
            NumberAnimation {
                duration: MatusMotion.scaledMs(350)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }
        }

        // Base container surface (Solid surface, zero border)
        Rectangle {
            anchors.fill: parent
            radius: matCard.cornerRadius
            color: matCard.activeCardBg

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Integrated bottom-left M3 shape blob (active in Shape mode, clipped to card corners)
        ClippingRectangle {
            visible: root.isShapeMode
            anchors.fill: parent
            radius: matCard.cornerRadius
            color: "transparent"

            MaterialShape {
                id: matBgShape

                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.leftMargin: -Math.round(20 * Theming.paddingMultiplier)
                anchors.bottomMargin: -Math.round(20 * Theming.paddingMultiplier)
                implicitSize: Math.round((70 + 96 * matCard.fillLevel) * Theming.paddingMultiplier)
                shape: matCard.currentShapePresetInt
                color: matCard.isWarning ? Theming.withAlpha(Theming.error, 0.35 + 0.35 * matCard.fillLevel) : Theming.withAlpha(matCard.accentColor, 0.22 + 0.45 * matCard.fillLevel)
                transform: Rotation {
                    origin.x: matBgShape.width / 2
                    origin.y: matBgShape.height / 2
                    angle: matCard.shapeRotationAngle

                    Behavior on angle {
                        NumberAnimation {
                            duration: MatusMotion.scaledMs(600)
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveExpressiveDecel
                        }
                    }
                }

                Behavior on implicitSize {
                    NumberAnimation {
                        duration: MatusMotion.scaledMs(500)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveStandardDecel
                    }
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Live GPU-accelerated liquid wave fill (single shader pass, rounded-rect SDF masked, active in Wave & Linear modes)
        ShaderEffect {
            property real itemWidth: width
            property real itemHeight: height
            property real fill: matCard.fillLevel
            property real phase: root.phase
            property real amplitude: matCard.currentAmplitude
            property real cornerRadius: matCard.cornerRadius
            property color colorWave: matCard.activeWaveColor

            visible: !root.isShapeMode
            anchors.fill: parent
            blending: true
            fragmentShader: Qt.resolvedUrl("../../../../Shaders/qsb/liquidband.frag.qsb")

            onStatusChanged: {
                if (status === ShaderEffect.Error)
                    MatusLogger.error("MatLiqCard", "MaterialResourceCard shader error: " + log);
            }
        }

        // Dry / unsubmerged content layer (always active, positioned consistently across all modes)
        Item {
            id: matDryContent

            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)

            // Top Header: Shape Badge
            Item {
                id: matDryBadge

                anchors.left: parent.left
                anchors.top: parent.top
                width: matCard.badgeSize
                height: matCard.badgeSize

                MaterialShape {
                    anchors.fill: parent
                    shapeString: matCard.shapePreset
                    color: Theming.withAlpha(matCard.activeWaveColor, 0.18)

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: matCard.iconName
                    font.pixelSize: matCard.iconSize
                    fill: 1
                    color: matCard.activeWaveColor

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }
            }

            // Top Header: Title
            MatusText {
                anchors.left: matDryBadge.right
                anchors.leftMargin: Theming.spacingSm
                anchors.verticalCenter: matDryBadge.verticalCenter
                text: matCard.title
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                color: Theming.surfaceOn
            }

            // Top Header: Secondary Metric
            MatusText {
                anchors.right: parent.right
                anchors.verticalCenter: matDryBadge.verticalCenter
                text: matCard.headerMetric
                size: Theming.fontSizeSmallest
                weight: MatusText.Weight.Regular
                color: Theming.withAlpha(Theming.surfaceOn, 0.7)
            }

            // Big Percentage Value
            MatusText {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: matDrySubtitle.top
                anchors.bottomMargin: Math.round(2 * Theming.spacingMultiplier)
                text: Math.round(matCard.valuePercent) + "%"
                size: Theming.fontSizeDisplay
                axes: ({
                        "wght": 650,
                        "wdth": 100
                    })
                color: Theming.surfaceOn
            }

            // Subtitle
            MatusText {
                id: matDrySubtitle

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                text: matCard.subtitle
                size: Theming.fontSizeSmallest
                weight: MatusText.Weight.Regular
                color: Theming.withAlpha(Theming.surfaceOn, 0.65)
                elide: Text.ElideRight
            }
        }

        // Submerged content layer (clipped to liquid level, active in Wave & Linear modes for AAA contrast)
        Item {
            id: matLiquidClip

            visible: !root.isShapeMode
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            clip: true
            height: Math.round(matCard.height * matCard.fillLevel)

            Item {
                y: matLiquidClip.height - matCard.height
                width: matCard.width
                height: matCard.height

                Item {
                    anchors.fill: parent
                    anchors.margins: Math.round(14 * Theming.paddingMultiplier)

                    // Top Header (Submerged): Shape Badge
                    Item {
                        id: matSubmergedBadge

                        anchors.left: parent.left
                        anchors.top: parent.top
                        width: matCard.badgeSize
                        height: matCard.badgeSize

                        MaterialShape {
                            anchors.fill: parent
                            shapeString: matCard.shapePreset
                            color: Theming.withAlpha(matCard.activeOnColor, 0.25)
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            text: matCard.iconName
                            font.pixelSize: matCard.iconSize
                            fill: 1
                            color: matCard.activeOnColor
                        }
                    }

                    // Top Header (Submerged): Title
                    MatusText {
                        anchors.left: matSubmergedBadge.right
                        anchors.leftMargin: Theming.spacingSm
                        anchors.verticalCenter: matSubmergedBadge.verticalCenter
                        text: matCard.title
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Medium
                        color: matCard.activeOnColor
                    }

                    // Top Header (Submerged): Secondary Metric
                    MatusText {
                        anchors.right: parent.right
                        anchors.verticalCenter: matSubmergedBadge.verticalCenter
                        text: matCard.headerMetric
                        size: Theming.fontSizeSmallest
                        weight: MatusText.Weight.Regular
                        color: Theming.withAlpha(matCard.activeOnColor, 0.85)
                    }

                    // Big Percentage Value (Submerged)
                    MatusText {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: matSubmergedSubtitle.top
                        anchors.bottomMargin: Math.round(2 * Theming.spacingMultiplier)
                        text: Math.round(matCard.valuePercent) + "%"
                        size: Theming.fontSizeDisplay
                        axes: ({
                                "wght": 650,
                                "wdth": 100
                            })
                        color: matCard.activeOnColor
                    }

                    // Subtitle (Submerged)
                    MatusText {
                        id: matSubmergedSubtitle

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        text: matCard.subtitle
                        size: Theming.fontSizeSmallest
                        weight: MatusText.Weight.Regular
                        color: Theming.withAlpha(matCard.activeOnColor, 0.8)
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    // Material 3 Expressive Frosted Blur Resource Card
    component BlurResourceCard: Item {
        id: blurCard

        // --- Public API ---
        property string title: ""
        property string headerMetric: ""
        property string subtitle: ""
        property string iconName: ""
        property string shapePreset: "Circle"
        property var shapePool: []
        property real valuePercent: 0
        property bool isWarning: false
        property color accentColor: Theming.primary
        property color accentOn: Theming.primaryOn
        property color containerColor: Theming.primaryContainer

        // --- Local State ---
        readonly property real targetFill: Math.max(0.04, Math.min(0.98, blurCard.valuePercent / 100))
        property real fillLevel: targetFill
        readonly property real cornerRadius: Math.round(26 * Theming.paddingMultiplier)
        readonly property real badgeSize: Math.round(28 * Theming.paddingMultiplier)
        readonly property real iconSize: Math.round(15 * Theming.paddingMultiplier)
        readonly property real targetAmplitude: root.isWaveMode ? Math.round(4 * Theming.paddingMultiplier) : 0
        property real currentAmplitude: targetAmplitude
        readonly property color activeWaveColor: blurCard.isWarning ? Theming.error : blurCard.accentColor
        readonly property color activeOnColor: blurCard.isWarning ? Theming.errorOn : blurCard.accentOn

        // Shape morphing pool index & rotation
        readonly property int targetPoolIndex: {
            if (!blurCard.shapePool || blurCard.shapePool.length === 0)
                return 0;
            var binSize = 100 / blurCard.shapePool.length;
            var rawIdx = Math.floor(Math.abs(blurCard.valuePercent) / Math.max(1, binSize));
            return Math.max(0, Math.min(blurCard.shapePool.length - 1, rawIdx));
        }
        property int currentPoolIndex: targetPoolIndex
        property real shapeRotationAngle: 0
        readonly property int currentShapePresetInt: getShapeFromPool(blurCard.currentPoolIndex)

        // --- Helper Functions ---
        function getShapeFromPool(idx) {
            if (blurCard.shapePool && blurCard.shapePool.length > 0) {
                var safeIdx = Math.max(0, Math.min(blurCard.shapePool.length - 1, idx));
                return blurCard.shapePool[safeIdx];
            }
            return MaterialShape.Shape.Circle;
        }

        onTargetPoolIndexChanged: {
            if (blurCard.currentPoolIndex !== blurCard.targetPoolIndex) {
                blurCard.currentPoolIndex = blurCard.targetPoolIndex;
                if (root.isShapeMode) {
                    blurCard.shapeRotationAngle = (blurCard.shapeRotationAngle === 0) ? 16 : ((blurCard.shapeRotationAngle > 0) ? -16 : 0);
                }
            }
        }

        implicitWidth: root.cardWidth
        implicitHeight: root.cardHeight
        width: implicitWidth
        height: implicitHeight

        // Smooth spatial gliding and morphing when orientation changes (vertical <-> horizontal)
        Behavior on x {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        Behavior on y {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        Behavior on width {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationNormal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        Behavior on height {
            enabled: root.animationsReady && root.cardType === ""

            NumberAnimation {
                duration: MatusMotion.durationNormal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        // Smooth wave height transition on resource value updates
        Behavior on fillLevel {
            NumberAnimation {
                duration: MatusMotion.scaledMs(450)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }
        }

        // Smooth wave amplitude transition when toggling between Wave and Linear modes
        Behavior on currentAmplitude {
            NumberAnimation {
                duration: MatusMotion.scaledMs(350)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardDecel
            }
        }

        // Reusable GPU Liquid Frosted Bokeh Blur Backdrop
        MatusDitherBlur {
            anchors.fill: parent
            cornerRadius: blurCard.cornerRadius
            canvasX: root.canvasX + blurCard.x
            canvasY: root.canvasY + blurCard.y
            screenWidth: root.screenWidth
            screenHeight: root.screenHeight
        }

        // Frosted ambient container tint overlay
        Rectangle {
            anchors.fill: parent
            radius: blurCard.cornerRadius
            color: blurCard.isWarning ? Theming.withAlpha(Theming.errorContainer, 0.35) : Theming.withAlpha("#ffffff", 0.12)
            border.width: 1
            border.color: blurCard.isWarning ? Theming.withAlpha(Theming.error, 0.40) : Theming.withAlpha("#ffffff", 0.35)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on border.color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Integrated bottom-left M3 shape blob (active in Shape mode, clipped to card corners)
        ClippingRectangle {
            visible: root.isShapeMode
            anchors.fill: parent
            radius: blurCard.cornerRadius
            color: "transparent"

            MaterialShape {
                id: blurBgShape

                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.leftMargin: -Math.round(20 * Theming.paddingMultiplier)
                anchors.bottomMargin: -Math.round(20 * Theming.paddingMultiplier)
                implicitSize: Math.round((70 + 96 * blurCard.fillLevel) * Theming.paddingMultiplier)
                shape: blurCard.currentShapePresetInt
                color: blurCard.isWarning ? Theming.withAlpha(Theming.error, 0.40 + 0.35 * blurCard.fillLevel) : Theming.withAlpha(blurCard.accentColor, 0.25 + 0.45 * blurCard.fillLevel)
                transform: Rotation {
                    origin.x: blurBgShape.width / 2
                    origin.y: blurBgShape.height / 2
                    angle: blurCard.shapeRotationAngle

                    Behavior on angle {
                        NumberAnimation {
                            duration: MatusMotion.scaledMs(600)
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveExpressiveDecel
                        }
                    }
                }

                Behavior on implicitSize {
                    NumberAnimation {
                        duration: MatusMotion.scaledMs(500)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveStandardDecel
                    }
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Live GPU-accelerated liquid wave fill (single shader pass, rounded-rect SDF masked, active in Wave & Linear modes)
        ShaderEffect {
            property real itemWidth: width
            property real itemHeight: height
            property real fill: blurCard.fillLevel
            property real phase: root.phase
            property real amplitude: blurCard.currentAmplitude
            property real cornerRadius: blurCard.cornerRadius
            property color colorWave: blurCard.activeWaveColor

            visible: !root.isShapeMode
            anchors.fill: parent
            blending: true
            fragmentShader: Qt.resolvedUrl("../../../../Shaders/qsb/liquidband.frag.qsb")

            onStatusChanged: {
                if (status === ShaderEffect.Error)
                    MatusLogger.error("BlurCard", "BlurResourceCard shader error: " + log);
            }
        }

        // Dry / unsubmerged content layer (always active, positioned consistently across all modes)
        Item {
            id: blurDryContent

            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)

            // Top Header: Shape Badge
            Item {
                id: blurDryBadge

                anchors.left: parent.left
                anchors.top: parent.top
                width: blurCard.badgeSize
                height: blurCard.badgeSize

                MaterialShape {
                    anchors.fill: parent
                    shapeString: blurCard.shapePreset
                    color: Theming.withAlpha(blurCard.activeWaveColor, 0.22)

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: blurCard.iconName
                    font.pixelSize: blurCard.iconSize
                    fill: 1
                    color: blurCard.activeWaveColor

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }
            }

            // Top Header: Title
            MatusText {
                anchors.left: blurDryBadge.right
                anchors.leftMargin: Theming.spacingSm
                anchors.verticalCenter: blurDryBadge.verticalCenter
                text: blurCard.title
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
                color: Theming.surfaceOn
            }

            // Top Header: Secondary Metric
            MatusText {
                anchors.right: parent.right
                anchors.verticalCenter: blurDryBadge.verticalCenter
                text: blurCard.headerMetric
                size: Theming.fontSizeSmallest
                weight: MatusText.Weight.Medium
                color: Theming.withAlpha(Theming.surfaceOn, 0.75)
            }

            // Big Percentage Value
            MatusText {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: blurDrySubtitle.top
                anchors.bottomMargin: Math.round(2 * Theming.spacingMultiplier)
                text: Math.round(blurCard.valuePercent) + "%"
                size: Theming.fontSizeDisplay
                axes: ({
                        "wght": 900,
                        "wdth": 105
                    })
                color: Theming.surfaceOn
            }

            // Subtitle
            MatusText {
                id: blurDrySubtitle

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                text: blurCard.subtitle
                size: Theming.fontSizeSmallest
                weight: MatusText.Weight.Regular
                color: Theming.withAlpha(Theming.surfaceOn, 0.70)
                elide: Text.ElideRight
            }
        }

        // Submerged content layer (clipped to liquid level, active in Wave & Linear modes for AAA contrast)
        Item {
            id: blurLiquidClip

            visible: !root.isShapeMode
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            clip: true
            height: Math.round(blurCard.height * blurCard.fillLevel)

            Item {
                y: blurLiquidClip.height - blurCard.height
                width: blurCard.width
                height: blurCard.height

                Item {
                    anchors.fill: parent
                    anchors.margins: Math.round(14 * Theming.paddingMultiplier)

                    // Top Header (Submerged): Shape Badge
                    Item {
                        id: blurSubmergedBadge

                        anchors.left: parent.left
                        anchors.top: parent.top
                        width: blurCard.badgeSize
                        height: blurCard.badgeSize

                        MaterialShape {
                            anchors.fill: parent
                            shapeString: blurCard.shapePreset
                            color: Theming.withAlpha(blurCard.activeOnColor, 0.25)
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            text: blurCard.iconName
                            font.pixelSize: blurCard.iconSize
                            fill: 1
                            color: blurCard.activeOnColor
                        }
                    }

                    // Top Header (Submerged): Title
                    MatusText {
                        anchors.left: blurSubmergedBadge.right
                        anchors.leftMargin: Theming.spacingSm
                        anchors.verticalCenter: blurSubmergedBadge.verticalCenter
                        text: blurCard.title
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.DemiBold
                        color: blurCard.activeOnColor
                    }

                    // Top Header (Submerged): Secondary Metric
                    MatusText {
                        anchors.right: parent.right
                        anchors.verticalCenter: blurSubmergedBadge.verticalCenter
                        text: blurCard.headerMetric
                        size: Theming.fontSizeSmallest
                        weight: MatusText.Weight.Medium
                        color: Theming.withAlpha(blurCard.activeOnColor, 0.85)
                    }

                    // Big Percentage Value (Submerged)
                    MatusText {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: blurSubmergedSubtitle.top
                        anchors.bottomMargin: Math.round(2 * Theming.spacingMultiplier)
                        text: Math.round(blurCard.valuePercent) + "%"
                        size: Theming.fontSizeDisplay
                        axes: ({
                                "wght": 900,
                                "wdth": 105
                            })
                        color: blurCard.activeOnColor
                    }

                    // Subtitle (Submerged)
                    MatusText {
                        id: blurSubmergedSubtitle

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        text: blurCard.subtitle
                        size: Theming.fontSizeSmallest
                        weight: MatusText.Weight.Regular
                        color: Theming.withAlpha(blurCard.activeOnColor, 0.80)
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}

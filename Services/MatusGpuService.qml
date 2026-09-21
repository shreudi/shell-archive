pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// GPU usage and temperature metrics for the system monitor and settings.
// Fed natively by the Go daemon (matus) over Unix socket.
Item {
    id: root

    // --- Public API ---
    property int gpuUsage: 0
    property int gpuTemp: 0

    // "detecting" until the first metrics frame, then "nvidia", "generic" or "none".
    property string gpuType: "detecting"
    readonly property bool gpuAvailable: gpuType === "nvidia" || gpuType === "generic"

    // Detected GPUs: [{ key, name, slot, type }]
    property var gpuList: []
    readonly property int gpuCount: gpuList.length

    // Selection persists in MatusConfig and is clamped against the list
    readonly property int selectedIndex: gpuCount > 0 ? Math.min(MatusConfig.bar.widgets.monitors.gpuSelection, gpuCount - 1) : 0
    readonly property var selectedGpu: gpuCount > 0 ? gpuList[selectedIndex] : null
    readonly property string gpuName: selectedGpu ? selectedGpu.name : ""

    // Rolling histories (0-60 samples)
    readonly property int historySize: 60
    property var gpuUsageHistory: []
    property var gpuTempHistory: []

    // --- Local State ---

    // Ring-buffer push: newest sample last, capped at historySize.
    function pushHistory(array, value) {
        var next = array.slice();
        next.push(value);
        if (next.length > root.historySize)
            next.shift();
        return next;
    }

    // Commit one sample
    function commitSample(usage, temp) {
        if (!isNaN(usage)) {
            root.gpuUsage = Math.max(0, Math.min(100, usage));
            root.gpuUsageHistory = root.pushHistory(root.gpuUsageHistory, root.gpuUsage);
        }
        if (!isNaN(temp)) {
            root.gpuTemp = temp;
            root.gpuTempHistory = root.pushHistory(root.gpuTempHistory, root.gpuTemp);
        }
    }

    // --- Bindings & Listeners ---

    // Notify Go daemon when user changes the monitored GPU
    Connections {
        function onGpuSelectionChanged() {
            if (root.gpuCount < 2)
                return;
            root.gpuUsage = 0;
            root.gpuTemp = 0;
            root.gpuUsageHistory = [];
            root.gpuTempHistory = [];
            MatusDaemonService.send("set_gpu_selection", {
                "index": root.selectedIndex
            });
            MatusLogger.log("Gpu", "Monitored GPU switched to index " + root.selectedIndex + ": " + root.gpuName);
        }

        target: MatusConfig.bar.widgets.monitors
    }

    Connections {
        function onMessageReceived(type, data) {
            if (type !== "metrics" || !data || !data.gpu)
                return;

            var gpu = data.gpu;
            root.gpuType = gpu.type || "none";
            if (Array.isArray(gpu.list))
                root.gpuList = gpu.list;

            if (gpu.available)
                root.commitSample(gpu.usage, gpu.temp);
        }

        target: MatusDaemonService
    }
}

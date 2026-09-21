pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Unified hardware resource metrics for the system monitor widget.
// Fed natively by the Go daemon (matus) over Unix socket.
Item {
    id: root

    // --- Public API ---
    property int cpuUsage: 0
    property int memUsage: 0
    property int diskUsage: 0
    property int cpuTemp: 0
    property int memUsedMb: 0
    property int memTotalMb: 0
    property real diskTotalGb: 0
    property real diskUsedGb: 0

    // Rolling usage histories (0-60 samples)
    readonly property int historySize: 60
    property var cpuHistory: []
    property var memHistory: []
    property var tempHistory: []
    property var diskHistory: []

    // --- Local State ---
    readonly property bool isPopoutOpen: MatusOverlays.activeOverlay !== null && MatusOverlays.activeOverlay.toggleWidgetId === "systemMonitor"

    // Ring-buffer push: newest sample last, capped at historySize.
    function pushHistory(array, value) {
        var next = array.slice();
        next.push(value);
        if (next.length > root.historySize)
            next.shift();
        return next;
    }

    // --- Bindings & Listeners ---
    onIsPopoutOpenChanged: {
        if (MatusDaemonService.isConnected) {
            MatusDaemonService.send("set_metrics_interval", {
                "intervalMs": isPopoutOpen ? 1000 : 2000
            });
            if (isPopoutOpen)
                MatusDaemonService.send("get_metrics");
        }
    }

    Connections {
        function onMessageReceived(type, data) {
            if (type !== "metrics" || !data)
                return;

            if (data.cpu) {
                root.cpuUsage = data.cpu.usage ?? 0;
                root.cpuTemp = data.cpu.temp ?? 0;
                root.cpuHistory = root.pushHistory(root.cpuHistory, root.cpuUsage);
                root.tempHistory = root.pushHistory(root.tempHistory, root.cpuTemp);
            }

            if (data.memory) {
                root.memUsage = data.memory.usage ?? 0;
                root.memUsedMb = data.memory.usedMb ?? 0;
                root.memTotalMb = data.memory.totalMb ?? 0;
                root.memHistory = root.pushHistory(root.memHistory, root.memUsage);
            }

            if (data.disk) {
                root.diskUsage = data.disk.usage ?? 0;
                root.diskUsedGb = data.disk.usedGb ?? 0;
                root.diskTotalGb = data.disk.totalGb ?? 0;
                root.diskHistory = root.pushHistory(root.diskHistory, root.diskUsage);
            }
        }

        target: MatusDaemonService
    }
}

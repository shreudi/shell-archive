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

    // --- Local State ---
    readonly property bool isPopoutOpen: MatusOverlays.activeOverlay !== null && MatusOverlays.activeOverlay.toggleWidgetId === "systemMonitor"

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
        function onMetricsReceived(data) {
            if (!data)
                return;

            if (data.cpu) {
                root.cpuUsage = data.cpu.usage ?? 0;
                root.cpuTemp = data.cpu.temp ?? 0;
            }

            if (data.memory) {
                root.memUsage = data.memory.usage ?? 0;
                root.memUsedMb = data.memory.usedMb ?? 0;
                root.memTotalMb = data.memory.totalMb ?? 0;
            }

            if (data.disk) {
                root.diskUsage = data.disk.usage ?? 0;
                root.diskUsedGb = data.disk.usedGb ?? 0;
                root.diskTotalGb = data.disk.totalGb ?? 0;
            }
        }

        target: MatusDaemonService
    }
}

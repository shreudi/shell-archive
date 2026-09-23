pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Services

// Network throughput metrics for the system monitor.
// Fed natively by the Go daemon (matus) over Unix socket.
Item {
    id: root

    // --- Public API ---
    property real downloadSpeed: 0
    property real uploadSpeed: 0
    property real downloadTotal: 0
    property real uploadTotal: 0

    // 1024-threshold humaniser (KiB/MiB/GiB).
    function formatBytes(bytes) {
        if (bytes < 1024)
            return bytes.toFixed(1) + " B";
        if (bytes < 1024 * 1024)
            return (bytes / 1024).toFixed(1) + " KB";
        if (bytes < 1024 * 1024 * 1024)
            return (bytes / (1024 * 1024)).toFixed(1) + " MB";
        return (bytes / (1024 * 1024 * 1024)).toFixed(1) + " GB";
    }

    function formatBytesRate(bytes) {
        return formatBytes(bytes) + "/s";
    }

    // --- Listeners ---
    Connections {
        function onMetricsReceived(data) {
            if (!data || !data.network)
                return;

            var net = data.network;
            root.downloadSpeed = net.downSpeed ?? 0;
            root.uploadSpeed = net.upSpeed ?? 0;
            root.downloadTotal = net.downTotal ?? 0;
            root.uploadTotal = net.upTotal ?? 0;
        }

        target: MatusDaemonService
    }
}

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

    readonly property int historySize: 60
    property var downHistory: []
    property var upHistory: []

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

    // Ring-buffer push: newest sample last, capped at historySize.
    function pushHistory(array, value) {
        var next = array.slice();
        next.push(value);
        if (next.length > root.historySize + 1)
            next.shift();
        return next;
    }

    // --- Listeners ---
    Connections {
        function onMessageReceived(type, data) {
            if (type !== "metrics" || !data || !data.network)
                return;

            var net = data.network;
            root.downloadSpeed = net.downSpeed ?? 0;
            root.uploadSpeed = net.upSpeed ?? 0;
            root.downloadTotal = net.downTotal ?? 0;
            root.uploadTotal = net.upTotal ?? 0;

            root.downHistory = root.pushHistory(root.downHistory, root.downloadSpeed);
            root.upHistory = root.pushHistory(root.upHistory, root.uploadSpeed);
        }

        target: MatusDaemonService
    }
}

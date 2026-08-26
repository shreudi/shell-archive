pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// Network throughput for the system monitor popout, ported from caelestia's
// C++ NetworkUsage service (plugin/src/Caelestia/Services/networkusage.cpp)
// to pure QML. /proc/net/dev is re-read via FileView every second (zero
// process spawns); speeds are wrap-safe byte deltas over real elapsed time.
// Histories keep one extra sample so the graph's slide-out animation can move
// the oldest point fully off-canvas before dropping it.
Item {
    id: root

    // --- Public API ---
    property real downloadSpeed: 0

    // bytes/s
    property real uploadSpeed: 0

    // Session-cumulative bytes since service start.
    property real downloadTotal: 0
    property real uploadTotal: 0

    readonly property int historySize: 60
    readonly property int pollIntervalMs: 1000
    property var downHistory: []
    property var upHistory: []

    // --- Local State ---
    // -1 marks "no baseline yet" — the first read only seeds the counters.
    property real lastRx: -1
    property real lastTx: -1
    property real lastTickMs: 0

    // 1024-threshold humaniser (caelestia semantics: KB here is really KiB).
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

    // Ring-buffer push: newest sample last. The +1 capacity keeps the sample
    // that is currently sliding out of the graph addressable for one tick.
    function pushHistory(array, value) {
        var next = array.slice();
        next.push(value);
        if (next.length > root.historySize + 1)
            next.shift();
        return next;
    }

    // --- Bindings ---
    Component.onCompleted: netDevFile.reload()

    FileView {
        id: netDevFile

        path: "/proc/net/dev"

        // Sum rx (field 0) and tx (field 8) across all non-loopback interfaces.
        onLoaded: {
            var lines = text().split("\n");
            var rx = 0;
            var tx = 0;
            for (var i = 2; i < lines.length; i++) {
                var splitAt = lines[i].indexOf(":");
                if (splitAt < 0)
                    continue;
                var iface = lines[i].substring(0, splitAt).trim();
                if (iface === "lo")
                    continue;
                var fields = lines[i].substring(splitAt + 1).trim().split(/\s+/);
                if (fields.length < 9)
                    continue;
                rx += parseFloat(fields[0]) || 0;
                tx += parseFloat(fields[8]) || 0;
            }

            var now = Date.now();
            if (root.lastRx < 0) {
                root.lastRx = rx;
                root.lastTx = tx;
                root.lastTickMs = now;
                return;
            }

            var elapsed = (now - root.lastTickMs) / 1000;
            if (elapsed <= 0)
                return;

            var rxDelta = rx >= root.lastRx ? rx - root.lastRx : 0;
            var txDelta = tx >= root.lastTx ? tx - root.lastTx : 0;
            root.downloadSpeed = rxDelta / elapsed;
            root.uploadSpeed = txDelta / elapsed;
            root.downloadTotal += rxDelta;
            root.uploadTotal += txDelta;
            root.downHistory = root.pushHistory(root.downHistory, root.downloadSpeed);
            root.upHistory = root.pushHistory(root.upHistory, root.uploadSpeed);
            root.lastRx = rx;
            root.lastTx = tx;
            root.lastTickMs = now;
        }
    }

    Timer {
        interval: root.pollIntervalMs
        running: true
        repeat: true
        onTriggered: netDevFile.reload()
    }
}

pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

// Unified hardware resource metrics for the system monitor widget.
// Fast path (2s): kernel files via FileView reloads — zero process spawns.
// Slow path (5s, staggered): ONE merged sensors+df subprocess so the two
// spawns never land on a fast-poll frame (performance.md §3 timer convergence).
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

    // Rolling usage histories (0-100 samples), currently unconsumed — the popout
    // sparkline was retired — but collection stays intact for a future revival.
    // CPU/mem push on the fast path, temp/disk on the slow one.
    readonly property int historySize: 60
    property var cpuHistory: []
    property var memHistory: []
    property var tempHistory: []
    property var diskHistory: []

    // --- Local State ---
    readonly property bool isPopoutOpen: MatusOverlays.activeOverlay !== null && MatusOverlays.activeOverlay.toggleWidgetId === "systemMonitor"
    readonly property bool screenIsOff: MatusIdleService.screenIsOff
    property int lastIdle: 0
    property int lastTotal: 0
    property bool sensorsWarned: false

    // Ring-buffer push: newest sample last, capped at historySize.
    function pushHistory(array, value) {
        var next = array.slice();
        next.push(value);
        if (next.length > root.historySize)
            next.shift();
        return next;
    }

    // --- Bindings ---
    onIsPopoutOpenChanged: {
        if (isPopoutOpen) {
            statFile.reload();
            meminfoFile.reload();
            resourceProc.running = true;
        }
    }

    Component.onCompleted: {
        statFile.reload();
        meminfoFile.reload();
    }

    // /proc/stat cumulative counters → usage from inter-tick deltas.
    FileView {
        id: statFile

        path: "/proc/stat"

        onLoaded: {
            var raw = text();
            if (!raw)
                return;

            var line = raw.split("\n")[0];
            var p = line.trim().split(/\s+/);
            var idle = parseInt(p[4]) + parseInt(p[5]);
            var total = p.slice(1, 8).reduce((a, b) => {
                return a + parseInt(b);
            }, 0);
            if (root.lastTotal > 0 && total > root.lastTotal)
                root.cpuUsage = Math.round(100 * (1 - (idle - root.lastIdle) / (total - root.lastTotal)));
            if (root.lastTotal > 0)
                root.cpuHistory = root.pushHistory(root.cpuHistory, root.cpuUsage);

            root.lastTotal = total;
            root.lastIdle = idle;
        }
    }

    FileView {
        id: meminfoFile

        path: "/proc/meminfo"

        onLoaded: {
            var raw = text();
            if (!raw)
                return;

            var lines = raw.split("\n");
            var total = 0;
            var available = 0;
            for (var i = 0; i < lines.length; i++) {
                var line = lines[i];
                if (line.startsWith("MemTotal:")) {
                    total = parseInt(line.split(/\s+/)[1]) || 1;
                } else if (line.startsWith("MemAvailable:")) {
                    available = parseInt(line.split(/\s+/)[1]) || 0;
                }
            }
            if (total > 0)
                root.memUsage = Math.round(100 * (1 - available / total));
            root.memTotalMb = Math.round(total / 1024);
            root.memUsedMb = Math.round((total - available) / 1024);
            root.memHistory = root.pushHistory(root.memHistory, root.memUsage);
        }
    }

    // Line 1: first CPU package/Tctl/Tdie temperature ("+45.0"), line 2:
    // root filesystem used percent ("43"). Empty line 1 = no sensor tool.
    Process {
        id: resourceProc

        command: ["sh", "-c", "sensors 2>/dev/null | grep -m1 -E 'Package id 0:|Tctl:|Tdie:' | grep -m1 -oE '\\+[0-9]+(\\.[0-9]+)?'; echo '---'; df -k / 2>/dev/null | awk 'NR==2 {print $2 \" \" $3 \" \" $5}'"]

        stdout: StdioCollector {
            onStreamFinished: {
                var parts = this.text.split("---");
                var tempRaw = parts[0].trim();
                var diskRaw = parts.length > 1 ? parts[1].trim() : "";

                if (tempRaw.length > 0 && !isNaN(parseFloat(tempRaw))) {
                    root.cpuTemp = Math.round(parseFloat(tempRaw));
                    root.tempHistory = root.pushHistory(root.tempHistory, root.cpuTemp);
                } else if (!root.sensorsWarned) {
                    root.sensorsWarned = true;
                    MatusLogger.warn("Res", "lm-sensors unavailable or no CPU temperature sensor found");
                }

                if (diskRaw.length > 0) {
                    var diskParts = diskRaw.split(/\s+/);
                    if (diskParts.length >= 3) {
                        var totalKb = parseInt(diskParts[0]) || 0;
                        var usedKb = parseInt(diskParts[1]) || 0;
                        var pctRaw = diskParts[2];
                        if (pctRaw.endsWith("%")) {
                            root.diskUsage = parseInt(pctRaw) || 0;
                            root.diskHistory = root.pushHistory(root.diskHistory, root.diskUsage);
                        }
                        root.diskTotalGb = totalKb / 1024 / 1024;
                        root.diskUsedGb = usedKb / 1024 / 1024;
                    } else if (diskRaw.endsWith("%") && !isNaN(parseInt(diskRaw))) {
                        root.diskUsage = parseInt(diskRaw);
                        root.diskHistory = root.pushHistory(root.diskHistory, root.diskUsage);
                    }
                }
            }
        }
    }

    Timer {
        interval: root.isPopoutOpen ? 2000 : 6000
        running: !root.screenIsOff
        repeat: true
        onTriggered: {
            statFile.reload();
            meminfoFile.reload();
        }
    }

    Timer {
        interval: root.isPopoutOpen ? 4000 : 10000
        running: !root.screenIsOff
        repeat: true
        triggeredOnStart: false
        onTriggered: resourceProc.running = true
    }
}

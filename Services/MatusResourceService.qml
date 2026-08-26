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

    // --- Local State ---
    property int _lastIdle: 0
    property int _lastTotal: 0
    property bool _sensorsWarned: false

    // --- Bindings ---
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
            if (root._lastTotal > 0)
                root.cpuUsage = Math.round(100 * (1 - (idle - root._lastIdle) / (total - root._lastTotal)));

            root._lastTotal = total;
            root._lastIdle = idle;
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
        }
    }

    // Line 1: first CPU package/Tctl/Tdie temperature ("+45.0"), line 2:
    // root filesystem used percent ("43"). Empty line 1 = no sensor tool.
    Process {
        id: resourceProc

        command: ["sh", "-c", "sensors 2>/dev/null | grep -m1 -E 'Package id 0:|Tctl:|Tdie:' | grep -m1 -oE '\\+[0-9]+(\\.[0-9]+)?'; echo '---'; df -k / 2>/dev/null | awk 'NR==2 {print $5}'"]

        stdout: StdioCollector {
            onStreamFinished: {
                var parts = this.text.split("---");
                var tempRaw = parts[0].trim();
                var diskRaw = parts.length > 1 ? parts[1].trim() : "";

                if (tempRaw.length > 0 && !isNaN(parseFloat(tempRaw))) {
                    root.cpuTemp = Math.round(parseFloat(tempRaw));
                } else if (!root._sensorsWarned) {
                    root._sensorsWarned = true;
                    MatusLogger.warn("Res", "lm-sensors unavailable or no CPU temperature sensor found");
                }

                if (diskRaw.endsWith("%") && !isNaN(parseInt(diskRaw)))
                    root.diskUsage = parseInt(diskRaw);
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: {
            statFile.reload();
            meminfoFile.reload();
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: false
        onTriggered: resourceProc.running = true
    }
}

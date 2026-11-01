pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import qs.Core

// World clock service: the user's city list shown on the Dashboard world
// clock card (persisted JSON, MatusAlarmService storage pattern), plus a
// searchable timezone catalog from a one-shot `timedatectl list-timezones`
// scan with a static fallback list for non-systemd systems.
//
// City times: Qt's JS engine ignores the Intl `timeZone` option, so offsets
// come from a one-shot `TZ=<zone> date +%z` sweep (end4-pC's WorldClock
// pattern) — cached, refreshed on city changes and every 10 min for DST —
// then applied to the UTC getters.
Item {
    id: root

    // --- Public API ---
    property var cities: root.defaultCities
    property var catalog: root.fallbackCatalog
    property var offsets: ({})
    property int retainedCount: 0

    readonly property int minCities: 1
    readonly property int maxCities: 6
    readonly property string storagePath: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation).toString().replace(/^file:\/\//, "") + "/matushell/worldclock.json"

    // --- Local State ---
    property bool canSave: false
    property var scanResult: []

    // --- Time Anchor ---
    readonly property var now: systemClock.date
    readonly property bool use12hClock: {
        const fmt = MatusConfig.bar.widgets.clock.format;
        return /h/i.test(fmt) && !/H/.test(fmt);
    }
    readonly property bool uppercaseMeridiem: MatusConfig.bar.widgets.clock.format.indexOf("AP") !== -1

    readonly property var defaultCities: [
        {
            "name": "New York",
            "region": "America",
            "timeZone": "America/New_York"
        },
        {
            "name": "London",
            "region": "Europe",
            "timeZone": "Europe/London"
        },
        {
            "name": "Tokyo",
            "region": "Asia",
            "timeZone": "Asia/Tokyo"
        },
        {
            "name": "Sydney",
            "region": "Australia",
            "timeZone": "Australia/Sydney"
        }
    ]

    // Offline / non-systemd fallback — majors first so new slots get sensible picks.
    readonly property var fallbackCatalog: [
        {
            "name": "New York",
            "region": "America",
            "timeZone": "America/New_York"
        },
        {
            "name": "Los Angeles",
            "region": "America",
            "timeZone": "America/Los_Angeles"
        },
        {
            "name": "Chicago",
            "region": "America",
            "timeZone": "America/Chicago"
        },
        {
            "name": "Sao Paulo",
            "region": "America",
            "timeZone": "America/Sao_Paulo"
        },
        {
            "name": "London",
            "region": "Europe",
            "timeZone": "Europe/London"
        },
        {
            "name": "Paris",
            "region": "Europe",
            "timeZone": "Europe/Paris"
        },
        {
            "name": "Berlin",
            "region": "Europe",
            "timeZone": "Europe/Berlin"
        },
        {
            "name": "Moscow",
            "region": "Europe",
            "timeZone": "Europe/Moscow"
        },
        {
            "name": "Istanbul",
            "region": "Europe",
            "timeZone": "Europe/Istanbul"
        },
        {
            "name": "Tokyo",
            "region": "Asia",
            "timeZone": "Asia/Tokyo"
        },
        {
            "name": "Seoul",
            "region": "Asia",
            "timeZone": "Asia/Seoul"
        },
        {
            "name": "Shanghai",
            "region": "Asia",
            "timeZone": "Asia/Shanghai"
        },
        {
            "name": "Hong Kong",
            "region": "Asia",
            "timeZone": "Asia/Hong_Kong"
        },
        {
            "name": "Singapore",
            "region": "Asia",
            "timeZone": "Asia/Singapore"
        },
        {
            "name": "Dubai",
            "region": "Asia",
            "timeZone": "Asia/Dubai"
        },
        {
            "name": "Delhi",
            "region": "Asia",
            "timeZone": "Asia/Kolkata"
        },
        {
            "name": "Sydney",
            "region": "Australia",
            "timeZone": "Australia/Sydney"
        },
        {
            "name": "Auckland",
            "region": "Pacific",
            "timeZone": "Pacific/Auckland"
        },
        {
            "name": "Cairo",
            "region": "Africa",
            "timeZone": "Africa/Cairo"
        },
        {
            "name": "Johannesburg",
            "region": "Africa",
            "timeZone": "Africa/Johannesburg"
        }
    ]

    // --- Functions ---
    function retain() {
        root.retainedCount++;
        if (root.retainedCount === 1)
            root.refreshOffsets();
    }

    function release() {
        if (root.retainedCount > 0)
            root.retainedCount--;
    }

    function save() {
        if (!root.canSave) {
            MatusLogger.warn("WClock", "Skipping save — cities file failed to load");
            return;
        }
        cityFile.setText(JSON.stringify({
            "version": 1,
            "cities": root.cities
        }, null, 2));
    }

    // Resize the slot list; growth appends the first catalog city not shown yet.
    function setCount(count) {
        const n = Math.max(root.minCities, Math.min(root.maxCities, count));
        if (n === root.cities.length)
            return;
        let next = root.cities.slice(0, n);
        while (next.length < n) {
            next.push(root.firstUnusedCity(next));
        }
        root.cities = next;
        save();
        MatusLogger.log("WClock", "City count set to " + n);
    }

    function assignCity(index, entry) {
        if (index < 0 || index >= root.cities.length || !entry)
            return;
        root.cities = root.cities.map((c, i) => i === index ? {
                "name": entry.name,
                "region": entry.region,
                "timeZone": entry.timeZone
            } : c);
        save();
        MatusLogger.log("WClock", "Slot " + index + " → " + entry.timeZone);
    }

    function firstUnusedCity(list) {
        const used = {};
        for (let i = 0; i < list.length; i++) {
            if (list[i]?.timeZone)
                used[list[i].timeZone] = true;
        }
        for (let i = 0; i < root.catalog.length; i++) {
            if (root.catalog[i]?.timeZone && !used[root.catalog[i].timeZone])
                return root.catalog[i];
        }
        return root.catalog[0] ?? root.defaultCities[0];
    }

    // Zone offset sweep — one bash process formats all configured cities at
    // once; debounced so bulk city edits cost a single spawn.
    function refreshOffsets() {
        offsetRefreshDebounce.restart();
    }

    function cityTimeString(tz) {
        const offset = root.offsets[tz];
        if (offset === undefined || offset === null)
            return "--:--";
        const d = new Date(root.now.getTime() + offset * 60000);
        const m = String(d.getUTCMinutes()).padStart(2, "0");
        const h = d.getUTCHours();
        if (root.use12hClock) {
            const h12 = h % 12 || 12;
            const suffix = root.uppercaseMeridiem ? (h >= 12 ? "PM" : "AM") : (h >= 12 ? "pm" : "am");
            return String(h12).padStart(2, "0") + ":" + m + " " + suffix;
        }
        return String(h).padStart(2, "0") + ":" + m;
    }

    onCitiesChanged: root.refreshOffsets()

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", storagePath.substring(0, storagePath.lastIndexOf("/"))]);
        cityFile.reload();
        root.refreshOffsets();
    }

    SystemClock {
        id: systemClock

        precision: SystemClock.Minutes
    }

    // DST safety: offsets drift with daylight saving, so re-sweep periodically while retained.
    Timer {
        id: offsetRefreshTimer

        interval: 600000
        repeat: true
        running: root.retainedCount > 0
        onTriggered: root.refreshOffsets()
    }

    Timer {
        id: offsetRefreshDebounce

        interval: 150
        repeat: false
        onTriggered: {
            const zones = root.cities.map(c => "'" + String(c.timeZone).replace(/['\\]/g, "") + "'").join(" ");
            if (zones === "")
                return;
            offsetProc.command = ["bash", "-c", "for tz in " + zones + "; do printf '%s %s\\n' \"$tz\" \"$(TZ=\"$tz\" date +%z)\"; done"];
            offsetProc.running = true;
        }
    }

    Process {
        id: offsetProc

        stdout: StdioCollector {
            onStreamFinished: {
                const cache = Object.assign({}, root.offsets);
                for (const line of text.trim().split("\n")) {
                    const parts = line.trim().split(" ");
                    const m = (parts[1] ?? "").match(/^([+-])(\d{2})(\d{2})$/);
                    if (parts[0])
                        cache[parts[0]] = m ? (m[1] === "-" ? -1 : 1) * (parseInt(m[2]) * 60 + parseInt(m[3])) : null;
                }
                root.offsets = cache;
            }
        }
    }

    // One-shot zone scan — parsed incrementally per line, assigned once on
    // exit (never inside a binding; performance §5).
    Process {
        id: zoneScan

        running: true
        command: ["timedatectl", "list-timezones"]

        stdout: SplitParser {
            onRead: data => {
                const zone = data.trim();
                const parts = zone.split("/");
                if (parts.length < 2)
                    return;
                scanResult.push({
                    "name": parts[parts.length - 1].replace(/_/g, " "),
                    "region": parts[parts.length - 2],
                    "timeZone": zone
                });
            }
        }

        onExited: {
            if (scanResult.length > 0) {
                root.catalog = scanResult;
                MatusLogger.log("WClock", scanResult.length + " timezones indexed");
            } else {
                MatusLogger.warn("WClock", "timedatectl unavailable — using fallback catalog");
            }
        }
    }

    FileView {
        id: cityFile

        path: root.storagePath
        watchChanges: false
        printErrors: false
        blockWrites: true
        onLoaded: {
            try {
                const content = cityFile.text();
                if (content && content.trim() !== "") {
                    const parsed = JSON.parse(content);
                    if (parsed && Array.isArray(parsed.cities) && parsed.cities.length > 0) {
                        root.cities = parsed.cities;
                    }
                }
                root.canSave = true;
            } catch (e) {
                MatusLogger.warn("WClock", "Failed to parse worldclock.json: " + e);
            }
        }
        onLoadFailed: function (error) {
            if (error === FileViewError.FileNotFound) {
                root.canSave = true;
                save();
            } else {
                // Corrupt file — keep it on disk for manual recovery instead
                // of letting the next save wipe it
                MatusLogger.error("WClock", "Failed to load cities file: " + error);
            }
        }
    }
}

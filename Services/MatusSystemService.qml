pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// System identity: username, uptime, distro info.
// Single source of truth for the data previously duplicated across
// UserSection, HubUserButton, UserAccountView, and OsIcon.
// Uptime is read once at startup (/proc/uptime) and refreshed on the minute
// via SystemClock; boot time is fixed so no polling is needed.
// /etc/os-release is parsed once for PRETTY_NAME/ID/LOGO.
Item {
    id: root

    // --- Public API ---

    property string username: Quickshell.env("USER") || "user"

    // Bare formatted duration, no "up " prefix. Callers add their own prefix.
    property string uptimeString: "0 minutes"

    property string distroName: "Linux"
    property string distroId: ""
    property string distroLogo: ""

    // --- Internal state ---

    property real _bootTimeMs: 0

    function _updateUptime() {
        if (root._bootTimeMs <= 0)
            return;
        const now = new Date().getTime();
        const diffMs = now - root._bootTimeMs;
        const diffMinutes = Math.floor(diffMs / 60000);
        if (diffMinutes < 60) {
            root.uptimeString = diffMinutes + " minute" + (diffMinutes !== 1 ? "s" : "");
        } else {
            const hours = Math.floor(diffMinutes / 60);
            const minutes = diffMinutes % 60;
            const hourStr = hours + " hour" + (hours !== 1 ? "s" : "");
            const minuteStr = minutes > 0 ? ", " + minutes + " minute" + (minutes !== 1 ? "s" : "") : "";
            root.uptimeString = hourStr + minuteStr;
        }
    }

    function _parseOsRelease(text) {
        if (!text)
            return;
        var prettyMatch = text.match(/^PRETTY_NAME="?(.+?)"?$/m);
        var idMatch = text.match(/^ID="?(.+?)"?$/m);
        var logoMatch = text.match(/^LOGO="?(.+?)"?$/m);
        if (prettyMatch && prettyMatch[1])
            root.distroName = prettyMatch[1];
        if (idMatch && idMatch[1])
            root.distroId = idMatch[1];
        if (logoMatch && logoMatch[1])
            root.distroLogo = logoMatch[1];
    }

    // --- One-shot reads at startup ---

    FileView {
        path: "/proc/uptime"
        blockLoading: true

        onLoaded: {
            var parts = text().trim().split(" ");
            if (parts.length > 0) {
                var uptimeSeconds = parseFloat(parts[0]);
                if (!isNaN(uptimeSeconds)) {
                    root._bootTimeMs = new Date().getTime() - (uptimeSeconds * 1000);
                    root._updateUptime();
                }
            }
        }
    }

    FileView {
        path: "/etc/os-release"
        blockLoading: true

        onLoaded: root._parseOsRelease(text())
    }

    // --- Per-minute uptime refresh ---

    SystemClock {
        precision: SystemClock.Minutes
        onDateChanged: root._updateUptime()
    }
}

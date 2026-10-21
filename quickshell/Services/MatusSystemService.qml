pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// System identity: username, uptime, distro info.
// Single source of truth for the data previously duplicated across
// UserSection, HubTabButton, UserAccountView, and OsIcon.
// Uptime is read once at startup (/proc/uptime) and refreshed on the minute
// via SystemClock; boot time is fixed so no polling is needed.
// /etc/os-release is parsed once for PRETTY_NAME/ID/LOGO.
Item {
    id: root

    // --- Public API ---

    property string username: Quickshell.env("USER") || "user"
    property string hostname: Quickshell.env("HOSTNAME") || Quickshell.env("HOST") || "Linux Device"

    // Bare formatted duration, no "up " prefix. Callers add their own prefix.
    property string uptimeString: "0 minutes"

    property string distroName: "Linux"
    property string distroId: ""
    property string distroLogo: ""

    // Resolved distro icon URL ("image://icon/...") or "" if not found.
    // LOGO= field per os-release spec may be space-separated; first token
    // present in the icon theme wins. ID/ID-logo guesswork intentionally
    // omitted — distros own the LOGO= → icon-name contract.
    property string osLogo: ""
    property bool osLogoResolved: false

    // --- Internal state ---

    property real bootTimeMs: 0

    function updateUptime() {
        if (root.bootTimeMs <= 0)
            return;
        const now = new Date().getTime();
        const diffMs = now - root.bootTimeMs;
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

    function parseOsRelease(text) {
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
        root.resolveOsLogo();
    }

    function resolveOsLogo() {
        var candidates = root.distroLogo.split(" ").filter(n => n !== "");
        for (var i = 0; i < candidates.length; i++) {
            if (Quickshell.hasThemeIcon(candidates[i])) {
                root.osLogo = Quickshell.iconPath(candidates[i], true);
                root.osLogoResolved = true;
                return;
            }
        }
        root.osLogo = "";
        root.osLogoResolved = false;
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
                    root.bootTimeMs = new Date().getTime() - (uptimeSeconds * 1000);
                    root.updateUptime();
                }
            }
        }
    }

    FileView {
        path: "/etc/os-release"
        blockLoading: true

        onLoaded: root.parseOsRelease(text())
    }

    FileView {
        path: "/etc/hostname"
        blockLoading: true

        onLoaded: {
            const h = text().trim();
            if (h !== "")
                root.hostname = h;
        }
    }

    // --- Per-minute uptime refresh ---

    SystemClock {
        precision: SystemClock.Minutes
        onDateChanged: root.updateUptime()
    }
}

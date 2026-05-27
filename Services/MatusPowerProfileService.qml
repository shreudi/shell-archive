pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

Item {
    id: root

    property string activeProfile: "balanced"
    property var availableProfiles: ["balanced"]
    property bool available: false
    property string backend: "none"

    function setProfile(profile) {
        if (!root.available || root.backend === "none")
            return;

        if (root.availableProfiles.indexOf(profile) < 0)
            return;

        MatusLogger.log("Pow", "Setting profile to " + profile + " (" + root.backend + ")");
        root.activeProfile = profile;

        if (root.backend === "powerprofilesctl") {
            Quickshell.execDetached(["powerprofilesctl", "set", profile]);
        } else if (root.backend === "tlp") {
            var tlpProfile = profile;
            if (profile === "power-saver")
                tlpProfile = "BAT";
            else if (profile === "performance")
                tlpProfile = "AC";
            else
                tlpProfile = "auto";
            Quickshell.execDetached(["tlp", "set", tlpProfile]);
        }
    }

    function _parsePowerProfilesCtl(raw) {
        var lines = raw.trim().split("\n");
        var profiles = [];
        var active = "balanced";
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            var starMatch = line.match(/^\*\s+(\S+)/);
            if (starMatch) {
                active = starMatch[1];
                continue;
            }
            var profileMatch = line.match(/^\s{2}(\S+):$/);
            if (profileMatch) {
                var name = profileMatch[1];
                if (name !== "n/a")
                    profiles.push(name);

                continue;
            }
            var indirectMatch = line.match(/^(\S+):$/);
            if (indirectMatch) {
                var pName = indirectMatch[1];
                if (pName !== "n/a" && profiles.indexOf(pName) < 0)
                    profiles.push(pName);

            }
        }
        if (profiles.length === 0)
            return false;

        if (profiles.indexOf(active) < 0)
            profiles.push(active);

        root.availableProfiles = profiles;
        root.activeProfile = active;
        root.backend = "powerprofilesctl";
        root.available = true;
        MatusLogger.log("Pow", "Backend: powerprofilesctl (active: " + active + ", profiles: " + profiles.join(", ") + ")");
        return true;
    }

    function _parseTlp(raw) {
        var lines = raw.trim().split("\n");
        var active = "balanced";
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            var match = line.match(/(?:.*profile|.*mode).*?:\s*(\S+)/i);
            if (match) {
                var val = match[1].toLowerCase();
                if (val === "bat" || val === "powersave" || val === "battery")
                    active = "power-saver";
                else if (val === "ac" || val === "performance")
                    active = "performance";
                else
                    active = "balanced";
                break;
            }
        }
        root.availableProfiles = ["power-saver", "balanced", "performance"];
        root.activeProfile = active;
        root.backend = "tlp";
        root.available = true;
        MatusLogger.log("Pow", "Backend: tlp (active: " + active + ")");
        return true;
    }

    function poll() {
        if (ppdDetectProc.running)
            return;

        ppdDetectProc.running = true;
    }

    Component.onCompleted: {
        ppdDetectProc.running = true;
    }

    Process {
        id: ppdDetectProc

        command: ["powerprofilesctl", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root._parsePowerProfilesCtl(text))
                    return ;

                tlpDetectProc.running = true;
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0 && !root.available)
                    MatusLogger.log("Pow", "powerprofilesctl stderr (ignored): " + text.trim());

            }
        }
    }

    Process {
        id: tlpDetectProc

        command: ["sh", "-c", "tlp-stat -p 2>/dev/null || tlp-stat -s 2>/dev/null | grep -i 'power\\|profile\\|mode' || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.available)
                    return ;

                var out = text.trim();
                if (out.length > 0 && root._parseTlp(out))
                    return ;

                root.backend = "none";
                root.available = false;
                MatusLogger.log("Pow", "No power profile backend found");
            }
        }
    }

    Timer {
        interval: 30000
        running: root.available
        repeat: true
        onTriggered: root.poll()
    }
}

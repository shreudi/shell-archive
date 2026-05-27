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
    property string _sysfsPolicyPath: ""
    property int _monitorCrashCount: 0
    readonly property int _maxMonitorRetries: 5

    function setProfile(profile) {
        if (!root.available || root.backend === "none")
            return;

        if (root.availableProfiles.indexOf(profile) < 0)
            return;

        MatusLogger.log("Pow", "Setting profile to " + profile + " (" + root.backend + ")");
        root.activeProfile = profile;

        if (root.backend === "dbus") {
            Quickshell.execDetached(["busctl", "set-property", "--system", "net.hadess.PowerProfiles", "/net/hadess/PowerProfiles", "net.hadess.PowerProfiles", "ActiveProfile", "s", profile]);
        } else if (root.backend === "sysfs") {
            var governor = _profileToGovernor(profile);
            Quickshell.execDetached(["pkexec", "cpupower", "frequency-set", "-g", governor]);
        }
    }

    function _profileToGovernor(profile) {
        if (profile === "power-saver")
            return "powersave";

        if (profile === "performance")
            return "performance";

        return "ondemand";
    }

    function _governorToProfile(governor) {
        var g = governor.trim().toLowerCase();
        if (g === "powersave")
            return "power-saver";

        if (g === "performance")
            return "performance";

        return "balanced";
    }

    function _parseDbusActiveProfile(raw) {
        var match = raw.match(/s\s+"([^"]+)"/);
        return match ? match[1] : "";
    }

    function _parseDbusProfiles(raw) {
        var profiles = [];
        var regex = /"Profile"\s+s\s+"([^"]+)"/g;
        var match;
        while ((match = regex.exec(raw)) !== null) {
            if (profiles.indexOf(match[1]) < 0)
                profiles.push(match[1]);

        }
        return profiles;
    }

    function _startDbusMonitor() {
        if (dbusMonitorProc.running)
            return;

        dbusMonitorProc.running = true;
        root._monitorCrashCount = 0;
    }

    Component.onCompleted: {
        dbusReadActiveProc.running = true;
    }

    // --- Tier 1: D-Bus (net.hadess.PowerProfiles) ---

    Process {
        id: dbusReadActiveProc

        command: ["busctl", "get-property", "--system", "net.hadess.PowerProfiles", "/net/hadess/PowerProfiles", "net.hadess.PowerProfiles", "ActiveProfile"]
        stdout: StdioCollector {
            onStreamFinished: {
                var active = root._parseDbusActiveProfile(text);
                if (!active) {
                    sysfsDetectProc.running = true;
                    return;
                }

                root.activeProfile = active;
                dbusReadProfilesProc.running = true;
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (!root.available)
                    sysfsDetectProc.running = true;

            }
        }
    }

    Process {
        id: dbusReadProfilesProc

        command: ["busctl", "get-property", "--system", "net.hadess.PowerProfiles", "/net/hadess/PowerProfiles", "net.hadess.PowerProfiles", "Profiles"]
        stdout: StdioCollector {
            onStreamFinished: {
                var profiles = root._parseDbusProfiles(text);
                if (profiles.length === 0) {
                    profiles = [root.activeProfile];
                }
                if (profiles.indexOf(root.activeProfile) < 0)
                    profiles.push(root.activeProfile);

                root.availableProfiles = profiles;
                root.backend = "dbus";
                root.available = true;
                MatusLogger.log("Pow", "Backend: dbus (active: " + root.activeProfile + ", profiles: " + profiles.join(", ") + ")");
                root._startDbusMonitor();
            }
        }
    }

    Process {
        id: dbusMonitorProc

        command: ["gdbus", "monitor", "--system", "--dest", "net.hadess.PowerProfiles", "--object-path", "/net/hadess/PowerProfiles"]
        running: false

        stdout: SplitParser {
            onRead: data => {
                var line = data.trim();
                if (line.indexOf("PropertiesChanged") < 0)
                    return;

                var match = line.match(/ActiveProfile.*?<'([^']+)'>/);
                if (match) {
                    var newProfile = match[1];
                    if (newProfile !== root.activeProfile) {
                        root.activeProfile = newProfile;
                        MatusLogger.log("Pow", "D-Bus signal: profile changed to " + newProfile);
                    }
                }
            }
        }

        onExited: {
            if (root.backend !== "dbus")
                return;

            if (root._monitorCrashCount >= root._maxMonitorRetries) {
                MatusLogger.warn("Pow", "D-Bus monitor crashed " + root._monitorCrashCount + " times, giving up");
                return;
            }

            root._monitorCrashCount++;
            MatusLogger.warn("Pow", "D-Bus monitor exited unexpectedly, restarting (attempt " + root._monitorCrashCount + "/" + root._maxMonitorRetries + ")");
            dbusReadActiveProc.running = true;
        }
    }

    // --- Tier 2: sysfs (cpufreq governor) ---

    Process {
        id: sysfsDetectProc

        command: ["sh", "-c", "for p in /sys/devices/system/cpu/cpufreq/policy*/scaling_available_governors; do [ -r \"$p\" ] || continue; echo \"$p\"; cat \"$p\"; break; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = text.trim();
                if (!out) {
                    root.backend = "none";
                    root.available = false;
                    MatusLogger.log("Pow", "No power profile backend found");
                    return;
                }

                var lines = out.split("\n");
                var path = lines[0].trim();
                var governorsRaw = lines.length > 1 ? lines[1].trim() : "";

                if (!governorsRaw) {
                    root.backend = "none";
                    root.available = false;
                    MatusLogger.log("Pow", "No power profile backend found");
                    return;
                }

                var dir = path.replace("/scaling_available_governors", "");
                root._sysfsPolicyPath = dir;

                var governors = governorsRaw.split(/\s+/);
                var profiles = [];
                for (var i = 0; i < governors.length; i++)
                    profiles.push(root._governorToProfile(governors[i]));

                var unique = [];
                for (var j = 0; j < profiles.length; j++) {
                    if (unique.indexOf(profiles[j]) < 0)
                        unique.push(profiles[j]);

                }
                if (unique.length === 0)
                    unique = ["balanced"];

                root.availableProfiles = unique;
                root.backend = "sysfs";

                sysfsGovernorFile.path = dir + "/scaling_governor";
                sysfsGovernorFile.reload();

                root.available = true;
                MatusLogger.log("Pow", "Backend: sysfs (governors: " + governorsRaw + ")");
            }
        }
    }

    FileView {
        id: sysfsGovernorFile

        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            if (text() === "")
                return;

            var governor = text().trim();
            var profile = root._governorToProfile(governor);
            if (profile !== root.activeProfile) {
                root.activeProfile = profile;
                MatusLogger.log("Pow", "sysfs update: governor " + governor + " → profile " + profile);
            }
        }
    }

    Timer {
        id: monitorWatchdog

        interval: 10000
        running: root.available && root.backend === "dbus"
        repeat: true
        onTriggered: {
            if (!dbusMonitorProc.running) {
                MatusLogger.warn("Pow", "D-Bus monitor died, restarting");
                root._startDbusMonitor();
            }
        }
    }
}

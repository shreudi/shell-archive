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

    // Dynamic tracking for the D-Bus namespace
    property string dbusInterface: "org.freedesktop.UPower.PowerProfiles"
    property string dbusPath: "/org/freedesktop/UPower/PowerProfiles"

    property string _sysfsPolicyPath: ""
    property int _monitorCrashCount: 0
    readonly property int _maxMonitorRetries: 5

    function setProfile(profile) {
        if (!root.available || root.backend === "none")
            return;
        if (root.availableProfiles.indexOf(profile) < 0)
            return;

        MatusLogger.log("Pow", "Setting profile to " + profile + " (" + root.backend + ")");
        var previousProfile = root.activeProfile;
        root.activeProfile = profile;

        if (root.backend === "dbus") {
            dbusSetProfileProc._rollbackProfile = previousProfile;
            dbusSetProfileProc.command = ["busctl", "set-property", "--system", root.dbusInterface, root.dbusPath, root.dbusInterface, "ActiveProfile", "s", profile];
            dbusSetProfileProc.running = true;
        } else if (root.backend === "sysfs") {
            sysfsSetProfileProc._rollbackProfile = previousProfile;
            var governor = _profileToGovernor(profile);
            sysfsSetProfileProc.command = ["pkexec", "cpupower", "frequency-set", "-g", governor];
            sysfsSetProfileProc.running = true;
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
        if (raw.indexOf("power-saver") !== -1)
            profiles.push("power-saver");
        if (raw.indexOf("balanced") !== -1)
            profiles.push("balanced");
        if (raw.indexOf("performance") !== -1)
            profiles.push("performance");
        return profiles;
    }

    function _startDbusMonitor() {
        if (dbusMonitorProc.running)
            return;
        dbusMonitorProc.command = ["gdbus", "monitor", "--system", "--dest", root.dbusInterface, "--object-path", root.dbusPath];
        dbusMonitorProc.running = true;
    }

    Component.onCompleted: {
        dbusReadActiveProc.command = ["busctl", "get-property", "--system", root.dbusInterface, root.dbusPath, root.dbusInterface, "ActiveProfile"];
        dbusReadActiveProc.running = true;
    }

    Process {
        id: dbusSetProfileProc

        property string _rollbackProfile: ""

        onExited: exitCode => {
            if (exitCode !== 0 && _rollbackProfile && root.activeProfile !== _rollbackProfile) {
                root.activeProfile = _rollbackProfile;
                MatusLogger.warn("Pow", "D-Bus set failed, reverting to " + _rollbackProfile);
            }
        }
    }

    Process {
        id: sysfsSetProfileProc

        property string _rollbackProfile: ""

        onExited: exitCode => {
            if (exitCode !== 0 && _rollbackProfile && root.activeProfile !== _rollbackProfile) {
                root.activeProfile = _rollbackProfile;
                MatusLogger.warn("Pow", "sysfs set failed, reverting to " + _rollbackProfile);
            }
        }
    }

    // --- Tier 1: Cascading D-Bus Check ---

    Process {
        id: dbusReadActiveProc

        property string outputBuffer: ""

        stdout: StdioCollector {
            onStreamFinished: {
                dbusReadActiveProc.outputBuffer = text;
            }
        }

        // Handle logic when process fully exits to prevent stream race conditions
        onExited: exitCode => {
            if (exitCode === 0) {
                var active = root._parseDbusActiveProfile(outputBuffer);
                if (active) {
                    root.activeProfile = active;
                    dbusReadProfilesProc.command = ["busctl", "get-property", "--system", root.dbusInterface, root.dbusPath, root.dbusInterface, "Profiles"];
                    dbusReadProfilesProc.running = true;
                    return;
                }
            }

            // If we failed and were trying the modern interface, try legacy
            if (root.dbusInterface === "org.freedesktop.UPower.PowerProfiles") {
                root.dbusInterface = "net.hadess.PowerProfiles";
                root.dbusPath = "/net/hadess/PowerProfiles";
                dbusReadActiveProc.command = ["busctl", "get-property", "--system", root.dbusInterface, root.dbusPath, root.dbusInterface, "ActiveProfile"];
                dbusReadActiveProc.running = true;
            } else {
                // Both D-Bus attempts completely failed
                root.backend = "sysfs";
                sysfsDetectProc.running = true;
            }
        }
    }

    Process {
        id: dbusReadProfilesProc

        property string outputBuffer: ""

        stdout: StdioCollector {
            onStreamFinished: {
                dbusReadProfilesProc.outputBuffer = text;
            }
        }

        onExited: exitCode => {
            if (exitCode === 0) {
                var profiles = root._parseDbusProfiles(outputBuffer);
                if (profiles.length === 0)
                    profiles = [root.activeProfile];
                if (profiles.indexOf(root.activeProfile) < 0)
                    profiles.push(root.activeProfile);

                root.availableProfiles = profiles;
                root.backend = "dbus";
                root.available = true;
                MatusLogger.log("Pow", "Backend: dbus (active: " + root.activeProfile + ", interface: " + root.dbusInterface + ")");
                root._startDbusMonitor();
            }
        }
    }

    Process {
        id: dbusMonitorProc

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
                        root._monitorCrashCount = 0;
                    }
                }
            }
        }

        onExited: exitCode => {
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

    // --- Tier 2: sysfs Fallback ---

    Process {
        id: sysfsDetectProc

        property string outputBuffer: ""

        command: ["sh", "-c", "for p in /sys/devices/system/cpu/cpufreq/policy*/scaling_available_governors; do [ -r \"$p\" ] || continue; echo \"$p\"; cat \"$p\"; break; done"]

        stdout: StdioCollector {
            onStreamFinished: {
                sysfsDetectProc.outputBuffer = text;
            }
        }

        onExited: exitCode => {
            var out = outputBuffer.trim();
            if (!out || exitCode !== 0) {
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
            for (var i = 0; i < governors.length; i++) {
                profiles.push(root._governorToProfile(governors[i]));
            }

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

    FileView {
        id: sysfsGovernorFile

        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            var content = typeof text === "function" ? text() : (typeof data !== "undefined" ? data : "");
            if (!content || content.trim() === "")
                return;

            var governor = content.trim();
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
                MatusLogger.warn("Pow", "D-Bus monitor died, restarting via watchdog");
                root._startDbusMonitor();
            }
        }
    }
}

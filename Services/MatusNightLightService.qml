pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell.Io
import qs.Core

Item {
    id: root

    property bool nightLightEnabled: false
    property bool available: false
    property int currentTemp: 6500
    property string period: ""
    property string locationStr: ""

    readonly property string _configDir: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/gammastep"
    readonly property string _configPath: root._configDir + "/config.ini"

    function refresh() {
        statusProc.running = true;
    }

    function toggle() {
        if (!available)
            return;
        MatusLogger.log("NL", "Toggling night light");
        toggleProc.running = true;
        MatusConfig.nightLightEnabled = !MatusConfig.nightLightEnabled;
        root.nightLightEnabled = MatusConfig.nightLightEnabled;
    }

    function enable() {
        if (!available || enabled)
            return;
        MatusLogger.log("NL", "Enabling night light");
        toggleProc.running = true;
        MatusConfig.nightLightEnabled = true;
        root.nightLightEnabled = true;
    }

    function disable() {
        if (!available || !enabled)
            return;
        MatusLogger.log("NL", "Disabling night light");
        toggleProc.running = true;
        MatusConfig.nightLightEnabled = false;
        root.nightLightEnabled = false;
    }

    function applySettings() {
        MatusLogger.log("NL", "Applying settings: night=" + MatusConfig.nightLightNightTemp + "K day=" + MatusConfig.nightLightDayTemp + "K loc=" + MatusConfig.nightLightLocationMode);
        writeConfigProc.running = true;
    }

    Component.onCompleted: {
        checkProc.running = true;
    }

    Process {
        id: checkProc

        command: ["sh", "-c", "which gammastep 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (this.text.trim().length > 0) {
                    root.available = true;
                    root.nightLightEnabled = MatusConfig.nightLightEnabled;
                    MatusLogger.log("NL", "Gammastep available");
                    ensureConfigProc.running = true;
                } else {
                    root.available = false;
                    MatusLogger.log("NL", "Gammastep not found");
                }
            }
        }
    }

    Process {
        id: ensureConfigProc

        command: ["sh", "-c", "mkdir -p '" + root._configDir + "' && test -f '" + root._configPath + "' || cat > '" + root._configPath + "' << 'EOF'\n[general]\ntemp-day=" + MatusConfig.nightLightDayTemp + "\ntemp-night=" + MatusConfig.nightLightNightTemp + "\nfade=1\nadjustment-method=wayland\nlocation-provider=" + MatusConfig.nightLightLocationMode + "\n" + (MatusConfig.nightLightLocationMode === "manual" ? "\n[manual]\nlat=" + MatusConfig.nightLightLat + "\nlon=" + MatusConfig.nightLightLon + "\n" : "") + "EOF"]
        onExited: root.refresh()
    }

    Process {
        id: statusProc

        command: ["sh", "-c", "gammastep -p -l " + MatusConfig.nightLightLocationMode + " 2>&1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text;
                const tempMatch = out.match(/Color temperature:\s*(\d+)K/);
                if (tempMatch)
                    root.currentTemp = parseInt(tempMatch[1]);

                const periodMatch = out.match(/Period:\s*(\w+)/);
                if (periodMatch)
                    root.period = periodMatch[1];

                const locMatch = out.match(/Location:\s*(.+)/);
                if (locMatch)
                    root.locationStr = locMatch[1].trim();
            }
        }
    }

    Process {
        id: toggleProc

        command: ["sh", "-c", "pkill -USR1 gammastep 2>/dev/null"]
        onExited: root.refresh()
    }

    Process {
        id: writeConfigProc

        command: ["sh", "-c", "mkdir -p '" + root._configDir + "' && cat > '" + root._configPath + "' << 'EOF'\n[general]\ntemp-day=" + MatusConfig.nightLightDayTemp + "\ntemp-night=" + MatusConfig.nightLightNightTemp + "\nfade=1\nadjustment-method=wayland\nlocation-provider=" + MatusConfig.nightLightLocationMode + "\n" + (MatusConfig.nightLightLocationMode === "manual" ? "\n[manual]\nlat=" + MatusConfig.nightLightLat + "\nlon=" + MatusConfig.nightLightLon + "\n" : "") + "EOF\n"]
        onExited: restartProc.running = true
    }

    Process {
        id: restartProc

        command: ["sh", "-c", "pkill gammastep 2>/dev/null; sleep 0.5; gammastep &"]
        onExited: root.refresh()
    }

    Timer {
        interval: 10000
        running: root.available
        repeat: true
        onTriggered: root.refresh()
    }
}

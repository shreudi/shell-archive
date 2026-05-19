pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    property bool idleInhibited: MatusConfig.idleInhibited

    readonly property int _screenOffTimeout: MatusConfig.idleScreenOffTimeout
    readonly property int _suspendTimeout: MatusConfig.idleSuspendTimeout
    readonly property int _disabledFallback: 86400  // 24-hour fallback: effectively disables monitor when timeout is 0

    function toggle() {
        MatusConfig.idleInhibited = !MatusConfig.idleInhibited;
        root.idleInhibited = MatusConfig.idleInhibited;
        MatusLogger.log("Idle", root.idleInhibited ? "Idle inhibitor enabled" : "Idle inhibitor disabled");
    }

    Component.onCompleted: {
        MatusLogger.log("Idle", "Service initialized (inhibited: " + root.idleInhibited + ", screenOff: " + _screenOffTimeout + "s, suspend: " + (_suspendTimeout > 0 ? _suspendTimeout + "s" : "disabled") + ")");
    }

    onIdleInhibitedChanged: {
        MatusLogger.log("Idle", "Inhibitor changed, monitors will " + (root.idleInhibited ? "pause" : "resume"));
    }

    IdleMonitor {
        id: screenOffMonitor

        timeout: root._screenOffTimeout > 0 ? root._screenOffTimeout : root._disabledFallback
        respectInhibitors: true
        enabled: root._screenOffTimeout > 0 && !root.idleInhibited
        onIsIdleChanged: {
            if (isIdle) {
                MatusLogger.log("Idle", "Screen off timeout reached, dpms off");
                Hyprland.dispatch("dpms off");
            } else {
                MatusLogger.log("Idle", "User activity detected, dpms on");
                Hyprland.dispatch("dpms on");
            }
        }
    }

    IdleMonitor {
        id: suspendMonitor

        timeout: root._suspendTimeout > 0 ? root._suspendTimeout : root._disabledFallback
        respectInhibitors: true
        enabled: root._suspendTimeout > 0 && !root.idleInhibited
        onIsIdleChanged: {
            if (isIdle) {
                MatusLogger.log("Idle", "Suspend timeout reached, suspending");
                suspendProc.running = true;
            }
        }
    }

    Process {
        id: suspendProc

        command: ["systemctl", "suspend"]
        running: false
    }
}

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
    readonly property bool _suspendEnabled: MatusConfig.idleSuspendEnabled
    readonly property int _suspendTimeout: MatusConfig.idleSuspendTimeout

    property bool suspendCountdownActive: false
    property int suspendCountdownRemaining: 0

    signal suspendCountdownStarted()
    signal suspendCountdownTick(int remaining)
    signal suspendCountdownCancelled()

    function toggle() {
        MatusConfig.idleInhibited = !MatusConfig.idleInhibited;
        MatusLogger.log("Idle", root.idleInhibited ? "Idle inhibitor enabled" : "Idle inhibitor disabled");
    }

    function startSuspendCountdown() {
        if (root.suspendCountdownActive)
            return;

        root.suspendCountdownRemaining = 10;
        root.suspendCountdownActive = true;
        root.suspendCountdownStarted();
        MatusLogger.log("Idle", "Suspend countdown started (10s)");
        countdownTimer.start();
    }

    function cancelCountdown() {
        if (!root.suspendCountdownActive)
            return;

        countdownTimer.stop();
        suspendDelayTimer.stop();
        root.suspendCountdownActive = false;
        root.suspendCountdownRemaining = 0;
        root.suspendCountdownCancelled();
        MatusLogger.log("Idle", "Suspend countdown cancelled");
    }

    Component.onCompleted: {
        MatusLogger.log("Idle", "Service initialized (inhibited: " + root.idleInhibited + ", screenOff: " + _screenOffTimeout + "s, suspend: " + (_suspendEnabled ? _suspendTimeout + "s" : "disabled") + ")");
    }

    onIdleInhibitedChanged: {
        MatusLogger.log("Idle", "Inhibitor changed, monitors will " + (root.idleInhibited ? "pause" : "resume"));
    }

    Timer {
        id: countdownTimer

        interval: 1000
        repeat: true
        onTriggered: {
            root.suspendCountdownRemaining -= 1;
            root.suspendCountdownTick(root.suspendCountdownRemaining);
            if (root.suspendCountdownRemaining <= 0) {
                countdownTimer.stop();
                MatusLogger.log("Idle", "Suspend countdown finished, suspending");
                if (MatusConfig.idleLockBeforeSleep) {
                    // dispatch lock then delay suspend to give WlSessionLock time to establish
                    Hyprland.dispatch("global matushell:lock");
                    suspendDelayTimer.start();
                } else {
                    root.suspendCountdownActive = false;
                    root.suspendCountdownRemaining = 0;
                    Quickshell.execDetached(["systemctl", "suspend"]);
                }
            }
        }
    }

    Timer {
        id: suspendDelayTimer

        // 200ms delay allows the compositor to establish WlSessionLock surfaces
        // before systemctl suspend cuts power; Hyprland.dispatch is async
        interval: 200
        repeat: false
        onTriggered: {
            root.suspendCountdownActive = false;
            root.suspendCountdownRemaining = 0;
            Quickshell.execDetached(["systemctl", "suspend"]);
        }
    }

    Timer {
        id: dpmsOffTimer

        interval: 100
        repeat: false
        onTriggered: {
            MatusLogger.log("Idle", "dpms off");
            Hyprland.dispatch("dpms off");
        }
    }

    IdleMonitor {
        id: screenOffMonitor

        timeout: root._screenOffTimeout
        respectInhibitors: true
        enabled: root._screenOffTimeout > 0 && !root.idleInhibited
        onIsIdleChanged: {
            if (isIdle) {
                if (MatusConfig.idleLockBeforeSleep) {
                    MatusLogger.log("Idle", "Screen off timeout reached, locking before dpms off");
                    Hyprland.dispatch("global matushell:lock");
                    dpmsOffTimer.start();
                } else {
                    MatusLogger.log("Idle", "Screen off timeout reached, dpms off");
                    Hyprland.dispatch("dpms off");
                }
            } else {
                dpmsOffTimer.stop();
                MatusLogger.log("Idle", "User activity detected, dpms on");
                Hyprland.dispatch("dpms on");
            }
        }
    }

    IdleMonitor {
        id: suspendMonitor

        timeout: root._suspendTimeout
        respectInhibitors: true
        enabled: root._suspendEnabled && root._suspendTimeout > 0 && !root.idleInhibited
        onIsIdleChanged: {
            if (isIdle) {
                root.startSuspendCountdown();
            } else {
                root.cancelCountdown();
            }
        }
    }
}

pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    property bool idleInhibited: MatusConfig.idleInhibited

    readonly property bool _lockEnabled: MatusConfig.idleLockEnabled
    readonly property int _lockTimeout: MatusConfig.idleLockTimeout
    readonly property bool _screenOffEnabled: MatusConfig.idleScreenOffEnabled
    readonly property int _screenOffTimeout: MatusConfig.idleScreenOffTimeout
    readonly property bool _suspendEnabled: MatusConfig.idleSuspendEnabled
    readonly property int _suspendTimeout: MatusConfig.idleSuspendTimeout

    property bool suspendCountdownActive: false
    property int suspendCountdownRemaining: 0

    signal suspendCountdownStarted()
    signal suspendCountdownTick(int remaining)
    signal suspendCountdownCancelled()
    signal lockRequested()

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

    function restartMonitors() {
        if (monitorLoader.active) {
            monitorLoader.active = false;
            reloadMonitorsTimer.start();
        } else if (MatusConfig.configLoaded) {
            reloadMonitorsTimer.start();
        }
    }

    on_LockEnabledChanged: restartMonitors()
    on_LockTimeoutChanged: restartMonitors()
    on_ScreenOffEnabledChanged: restartMonitors()
    on_ScreenOffTimeoutChanged: restartMonitors()
    on_SuspendEnabledChanged: restartMonitors()
    on_SuspendTimeoutChanged: restartMonitors()

    onIdleInhibitedChanged: {
        MatusLogger.log("Idle", "Inhibitor changed, monitors will " + (root.idleInhibited ? "pause" : "resume"));
    }

    Component.onCompleted: {
        if (MatusConfig.configLoaded) {
            MatusLogger.log("Idle", "Service initialized (inhibited: " + root.idleInhibited + ", lock: " + (_lockEnabled ? _lockTimeout + "s" : "disabled") + ", screenOff: " + (_screenOffEnabled ? _screenOffTimeout + "s" : "disabled") + ", suspend: " + (_suspendEnabled ? _suspendTimeout + "s" : "disabled") + ")");
        }
    }

    Connections {
        function onConfigLoadedChanged() {
            if (MatusConfig.configLoaded) {
                MatusLogger.log("Idle", "Service initialized (inhibited: " + root.idleInhibited + ", lock: " + (_lockEnabled ? _lockTimeout + "s" : "disabled") + ", screenOff: " + (_screenOffEnabled ? _screenOffTimeout + "s" : "disabled") + ", suspend: " + (_suspendEnabled ? _suspendTimeout + "s" : "disabled") + ")");
            }
        }

        target: MatusConfig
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

                root.suspendCountdownActive = false;
                root.suspendCountdownRemaining = 0;

                if (MatusConfig.idleLockBeforeSleep) {
                    // dispatch lock then delay suspend to give WlSessionLock time to establish
                    root.lockRequested();
                    suspendDelayTimer.start();
                } else {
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
            Quickshell.execDetached(["systemctl", "suspend"]);
        }
    }

    Timer {
        id: dpmsOffTimer

        interval: 200
        repeat: false
        onTriggered: {
            MatusLogger.log("Idle", "dpms off");
            Hyprland.dispatch("dpms off");
        }
    }

    Timer {
        id: lockWakeDebounceTimer

        interval: 1500
        repeat: false
    }

    Timer {
        id: reloadMonitorsTimer

        interval: 50
        repeat: false
        onTriggered: monitorLoader.active = true
    }

    Loader {
        id: monitorLoader

        active: MatusConfig.configLoaded
        sourceComponent: Item {
            IdleMonitor {
                id: lockMonitor

                timeout: root._lockTimeout
                respectInhibitors: true
                enabled: root._lockEnabled && root._lockTimeout > 0 && !root.idleInhibited
                onIsIdleChanged: {
                    if (isIdle) {
                        MatusLogger.log("Idle", "Lock timeout reached, locking");
                        lockWakeDebounceTimer.start();
                        root.lockRequested();
                    }
                }
            }

            IdleMonitor {
                id: screenOffMonitor

                timeout: root._screenOffTimeout
                respectInhibitors: true
                enabled: root._screenOffEnabled && root._screenOffTimeout > 0 && !root.idleInhibited
                onIsIdleChanged: {
                    if (isIdle) {
                        if (MatusConfig.idleLockBeforeSleep) {
                            MatusLogger.log("Idle", "Screen off timeout reached, locking before dpms off");
                            lockWakeDebounceTimer.start();
                            root.lockRequested();
                            dpmsOffTimer.start();
                        } else {
                            MatusLogger.log("Idle", "Screen off timeout reached, dpms off");
                            Hyprland.dispatch("dpms off");
                        }
                    } else {
                        if (lockWakeDebounceTimer.running) {
                            MatusLogger.log("Idle", "Ignoring artificial wake from lock surface creation (Screen Off)");
                            return;
                        }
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
                        if (lockWakeDebounceTimer.running) {
                            MatusLogger.log("Idle", "Ignoring artificial wake from lock surface creation (Suspend)");
                            return;
                        }
                        root.cancelCountdown();
                    }
                }
            }
        }
    }
}

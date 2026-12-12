pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Services

// Session power actions shared by the centered PowerMenu modal and the island
// power grid: action metadata, hold-confirm policy, and execution with the
// lock-before-sleep coordination. UI layers own their hold/confirm UX and only
// decide WHEN to call run() (the modal after its close animation, the island
// immediately on confirm).
Item {
    id: root

    // --- Local State ---
    property string pendingSleepAction: ""

    // --- Public API ---

    // Destructive actions require hold-to-confirm in every UI.
    function needsConfirm(action) {
        return action === "poweroff" || action === "reboot" || action === "logout"
    }

    // Icon + label metadata for an action. `key` is the modal's keyboard hint
    // badge; the island grid ignores it.
    function actionData(action) {
        switch (action) {
        case "poweroff":
            return {
                "icon": "power_settings_new",
                "label": "Power Off",
                "key": "P"
            }
        case "reboot":
            return {
                "icon": "restart_alt",
                "label": "Reboot",
                "key": "R"
            }
        case "suspend":
            return {
                "icon": "bedtime",
                "label": "Suspend",
                "key": "S"
            }
        case "hibernate":
            return {
                "icon": "mode_standby",
                "label": "Hibernate",
                "key": "H"
            }
        case "lock":
            return {
                "icon": "lock",
                "label": "Lock",
                "key": "L"
            }
        case "logout":
            return {
                "icon": "logout",
                "label": "Log Out",
                "key": "X"
            }
        default:
            return {
                "icon": "help",
                "label": action,
                "key": "?"
            }
        }
    }

    // Runs a session action. Suspend/hibernate honor lockBeforeSleep: the lock
    // screen is engaged first and the daemon session action is deferred until
    // the WlSessionLock has had time to establish (dispatch is async).
    function run(action) {
        switch (action) {
        case "poweroff":
            MatusLogger.log("Ses", "Executing: poweroff")
            MatusDaemonService.send("session_action", {
                "sessionAction": "poweroff"
            })
            break
        case "reboot":
            MatusLogger.log("Ses", "Executing: reboot")
            MatusDaemonService.send("session_action", {
                "sessionAction": "reboot"
            })
            break
        case "suspend":
            MatusLogger.log("Ses", "Executing: suspend")
            MatusIdleService.sleepRequested()
            if (MatusConfig.services.idle.lockBeforeSleep) {
                // Lock directly (no shortcut round-trip) so the WlSessionLock engage time is deterministic.
                MatusOverlays.flushOverlays()
                MatusLockService.lock()
                root.pendingSleepAction = "suspend"
                suspendDelayTimer.start()
            } else {
                MatusDaemonService.send("session_action", {
                    "sessionAction": "suspend"
                })
            }
            break
        case "hibernate":
            MatusLogger.log("Ses", "Executing: hibernate")
            MatusIdleService.sleepRequested()
            if (MatusConfig.services.idle.lockBeforeSleep) {
                // Lock directly (no shortcut round-trip) so the WlSessionLock engage time is deterministic.
                MatusOverlays.flushOverlays()
                MatusLockService.lock()
                root.pendingSleepAction = "hibernate"
                suspendDelayTimer.start()
            } else {
                MatusDaemonService.send("session_action", {
                    "sessionAction": "hibernate"
                })
            }
            break
        case "logout":
            MatusLogger.log("Ses", "Executing: logout")
            Hyprland.dispatch("hl.dsp.exit()")
            break
        case "lock":
            MatusLogger.log("Ses", "Executing: lock")
            Hyprland.dispatch("hl.dsp.global('matushell:lock')")
            break
        }
    }

    // Wait until the WlSessionLock has actually established before cutting power;
    // lock() engages it 260ms after the workspace switch, plus transition time.
    Timer {
        id: suspendDelayTimer

        property int lockWaits: 0

        interval: 350
        onTriggered: {
            if (root.pendingSleepAction !== "" && !MatusLockService.locked && lockWaits < 3) {
                lockWaits++
                suspendDelayTimer.start()
                return
            }
            lockWaits = 0
            const action = root.pendingSleepAction
            root.pendingSleepAction = ""
            if (action === "suspend")
                MatusDaemonService.send("session_action", {
                    "sessionAction": "suspend"
                })
            else if (action === "hibernate")
                MatusDaemonService.send("session_action", {
                    "sessionAction": "hibernate"
                })
        }
    }
}

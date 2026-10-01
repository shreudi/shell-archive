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
        return action === "poweroff" || action === "reboot" || action === "logout";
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
            };
        case "reboot":
            return {
                "icon": "restart_alt",
                "label": "Reboot",
                "key": "R"
            };
        case "suspend":
            return {
                "icon": "bedtime",
                "label": "Suspend",
                "key": "S"
            };
        case "hibernate":
            return {
                "icon": "mode_standby",
                "label": "Hibernate",
                "key": "H"
            };
        case "lock":
            return {
                "icon": "lock",
                "label": "Lock",
                "key": "L"
            };
        case "logout":
            return {
                "icon": "logout",
                "label": "Log Out",
                "key": "X"
            };
        default:
            return {
                "icon": "help",
                "label": action,
                "key": "?"
            };
        }
    }

    // Runs a session action. Suspend/hibernate honor lockBeforeSleep: the lock
    // screen is engaged first and the systemctl call is deferred until the
    // WlSessionLock has had time to establish (dispatch is async).
    function run(action) {
        switch (action) {
        case "poweroff":
            MatusLogger.log("Ses", "Executing: poweroff");
            Quickshell.execDetached(["systemctl", "poweroff"]);
            break;
        case "reboot":
            MatusLogger.log("Ses", "Executing: reboot");
            Quickshell.execDetached(["systemctl", "reboot"]);
            break;
        case "suspend":
            MatusLogger.log("Ses", "Executing: suspend");
            MatusIdleService.sleepRequested();
            if (MatusConfig.services.idle.lockBeforeSleep) {
                Hyprland.dispatch("hl.dsp.global('matushell:lock')");
                root.pendingSleepAction = "suspend";
                suspendDelayTimer.start();
            } else {
                Quickshell.execDetached(["systemctl", "suspend"]);
            }
            break;
        case "hibernate":
            MatusLogger.log("Ses", "Executing: hibernate");
            MatusIdleService.sleepRequested();
            if (MatusConfig.services.idle.lockBeforeSleep) {
                Hyprland.dispatch("hl.dsp.global('matushell:lock')");
                root.pendingSleepAction = "hibernate";
                suspendDelayTimer.start();
            } else {
                Quickshell.execDetached(["systemctl", "hibernate"]);
            }
            break;
        case "logout":
            MatusLogger.log("Ses", "Executing: logout");
            Hyprland.dispatch("hl.dsp.exit()");
            break;
        case "lock":
            MatusLogger.log("Ses", "Executing: lock");
            Hyprland.dispatch("hl.dsp.global('matushell:lock')");
            break;
        }
    }

    // 200ms delay allows WlSessionLock to establish before systemctl
    // suspend/hibernate — Hyprland.dispatch is async, the compositor needs
    // time to set up lock surfaces.
    Timer {
        id: suspendDelayTimer

        interval: 200
        onTriggered: {
            const action = root.pendingSleepAction;
            root.pendingSleepAction = "";
            if (action === "suspend")
                Quickshell.execDetached(["systemctl", "suspend"]);
            else if (action === "hibernate")
                Quickshell.execDetached(["systemctl", "hibernate"]);
        }
    }
}

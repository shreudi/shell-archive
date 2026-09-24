pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// One-shot alert helpers shared by the alarm/timer/pomodoro services: play a
// sound file with a paplay→pw-play fallback chain and post a desktop
// notification via notify-send.
QtObject {
    function sound(path) {
        Quickshell.execDetached(["bash", "-c", "paplay " + path + " 2>/dev/null || pw-play " + path + " 2>/dev/null || true"]);
    }

    function notify(icon, title, body, critical) {
        const args = ["notify-send", "-a", "Matushell"];
        if (critical)
            args.push("-u", "critical");
        args.push("-i", icon, title, body);
        Quickshell.execDetached(args);
    }
}
